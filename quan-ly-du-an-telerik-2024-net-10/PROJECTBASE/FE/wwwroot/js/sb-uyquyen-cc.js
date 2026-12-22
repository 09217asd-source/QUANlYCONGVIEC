/* 06/12/2026 — UỶ QUYỀN CHẤM CÔNG NHIỀU CẤP (tab «Uỷ quyền» của popup Chấm công nhanh — sb-chamnhanh.js nạp khi mở tab).
   window.SBUyQuyenCC.ve(khung, { api, duAnId, hoi, thongBao, qr })
   - Cây «ai uỷ quyền cho ai» của dự án: gốc = người CEO phân công quản lý chấm công, nhánh = người được uỷ quyền (cấp 1…n), thời hạn / vĩnh viễn,
     có tài khoản hay quét mã, số lượt đã chấm; thu hồi cả nhánh (người uỷ quyền / cấp trên / tự trả lại / ceo).
   - Lượt chấm 30 ngày gần nhất do người được uỷ quyền thực hiện, kèm chuỗi uỷ quyền lúc chấm.
   - Uỷ quyền mới: đăng nhập → chọn bất kỳ ai trong Thông tin nhân sự; quét mã (không tài khoản) → chỉ 1 người lao động đang phân công ở dự án.
   SQL: DOCUMENTS/ChamCong/ChamNhanh/uq_chamcong_nhieucap_06-12.sql (lệnh uq-ds / uq-tim / uq-cap / uq-thuhoi). */
(function () {
    "use strict";
    if (window.SBUyQuyenCC) return;
    function esc(s) { return String(s === null || s === undefined ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ngay(s) { return s ? String(s).slice(8, 10) + "/" + String(s).slice(5, 7) + "/" + String(s).slice(0, 4) : ""; }
    function luc(s) { return s ? String(s).slice(11, 16) + " " + String(s).slice(8, 10) + "/" + String(s).slice(5, 7) : ""; }
    function homNay(n) { var d = new Date(); d.setDate(d.getDate() + (n || 0)); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }

    var CSS = ".cn.cn-uq .cn-loc .sb-ngayvi-w,.cn.cn-uq .cn-loc .ngay,.cn.cn-uq .cn-loc .ca{display:none!important}" +
        ".uqc{display:flex;flex-direction:column;gap:10px}" +
        ".uqc-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px;justify-content:space-between;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;background:var(--color-white,#fff)}" +
        ".uqc-dau .t{flex:1 1 260px;min-width:0;line-height:1.45}.uqc-dau .t b{color:var(--primary-color,#3166b3)}.uqc-dau .phu{font-size:13px;color:var(--font-color,#7a869c)}" +
        ".uqc-nut{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:41px;min-width:max-content;padding:0 14px;border:1px solid var(--border-color,#d5dce6);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font:inherit;font-weight:600;cursor:pointer}" +
        ".uqc-nut.chinh{border-color:var(--primary-color,#3166b3)}.uqc-nut.do{color:var(--color-danger-text,#c0392b)}.uqc-nut[disabled]{opacity:.5;cursor:not-allowed}" +
        ".uqc-loc{display:flex;align-items:center;gap:8px;font-size:13px;color:var(--font-color,#7a869c);min-height:32px}.uqc-loc input{width:18px;height:18px}" +
        ".uqc-h{font-weight:700;margin:4px 0 0}" +
        ".uqc-cay{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);padding:4px 0;min-height:120px}" +
        ".uqc-n{display:flex;gap:10px;align-items:flex-start;padding:9px 12px;border-top:1px solid var(--border-color,#eef1f5)}.uqc-n:first-child{border-top:0}" +
        ".uqc-n .nhanh{flex:0 0 auto;color:var(--font-color,#9aa5b5);padding-top:2px;white-space:pre;font-family:monospace}" +
        ".uqc-n .noi{flex:1 1 auto;min-width:0;line-height:1.45}.uqc-n .ten{font-weight:700}.uqc-n .phu{font-size:13px;color:var(--font-color,#7a869c)}" +
        ".uqc-n.tat .ten,.uqc-n.tat .phu{text-decoration:line-through;opacity:.7}" +
        ".uqc-chip{display:inline-block;font-size:12px;line-height:20px;padding:0 7px;border-radius:10px;margin:0 4px 2px 0;border:1px solid var(--border-color,#d5dce6);white-space:nowrap}" +
        ".uqc-chip.hl{color:var(--color-success-text,#1f9d55);border-color:currentColor}.uqc-chip.cho{color:var(--color-warning-text,#d9822b);border-color:currentColor}" +
        ".uqc-chip.mat,.uqc-chip.thuhoi{color:var(--color-danger-text,#c0392b);border-color:currentColor}.uqc-chip.goc{color:var(--primary-color,#3166b3);border-color:currentColor}" +
        ".uqc-n .tac{flex:0 0 auto}" +
        ".uqc-l{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}" +
        ".uqc-l .d{padding:8px 12px;border-top:1px solid var(--border-color,#eef1f5);line-height:1.45}.uqc-l .d:first-child{border-top:0}.uqc-l .d .phu{font-size:13px;color:var(--font-color,#7a869c)}" +
        ".uqc-rong{padding:28px 12px;text-align:center;color:var(--font-color,#7a869c)}" +
        ".uqc-hop{position:fixed;inset:0;z-index:1075;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:10px}" +
        ".uqc-hop .k{background:var(--color-white,#fff);border-radius:10px;width:100%;max-width:520px;max-height:calc(100vh - 20px);display:flex;flex-direction:column;overflow:hidden}" +
        ".uqc-hop .k-dau{display:flex;align-items:center;gap:8px;padding:10px 12px;border-bottom:1px solid var(--border-color,#e2e7ee);font-weight:700}" +
        ".uqc-hop .k-dau span{flex:1;min-width:0}.uqc-hop .x{width:41px;height:41px;border:0;background:transparent;font-size:20px;cursor:pointer;color:var(--font-color,#7a869c)}" +
        ".uqc-hop .k-than{padding:12px;overflow:auto;display:flex;flex-direction:column;gap:10px}" +
        ".uqc-hop .k-chan{display:flex;gap:8px;padding:10px 12px;border-top:1px solid var(--border-color,#e2e7ee)}.uqc-hop .k-chan .uqc-nut{flex:1}" +
        ".uqc-hop label.n{font-weight:600;font-size:13px;display:block;margin-bottom:4px}" +
        ".uqc-hop input[type=text],.uqc-hop input[type=date]{width:100%;height:41px;border:1px solid var(--border-color,#d5dce6);border-radius:8px;padding:0 10px;font:inherit;box-sizing:border-box}" +
        ".uqc-2{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:8px}" +
        ".uqc-ds{border:1px solid var(--border-color,#e2e7ee);border-radius:8px;max-height:240px;overflow:auto}" +
        ".uqc-ds label{display:flex;gap:10px;align-items:flex-start;padding:8px 10px;border-top:1px solid var(--border-color,#eef1f5);cursor:pointer;line-height:1.4}.uqc-ds label:first-child{border-top:0}" +
        ".uqc-ds label.khoa{opacity:.55;cursor:not-allowed}.uqc-ds input{width:18px;height:18px;margin-top:2px;flex:0 0 auto}.uqc-ds .phu{font-size:12px;color:var(--font-color,#7a869c)}" +
        ".uqc-chon{display:flex;flex-wrap:wrap;gap:14px}.uqc-chon label{display:flex;align-items:center;gap:6px;min-height:32px;cursor:pointer}.uqc-chon input{width:18px;height:18px}" +
        ".uqc-luu{font-size:13px;color:var(--font-color,#7a869c);line-height:1.45}" +
        "@media (max-width:767.98px){.uqc-hop{padding:0}.uqc-hop .k{max-width:none;height:100%;max-height:none;border-radius:0}.uqc-dau .uqc-nut{flex:1 1 100%}.uqc-n{padding:9px 10px 9px calc(10px + (var(--c,0) - 1) * 14px);flex-wrap:wrap}.uqc-n:not(.con){padding-left:10px}.uqc-n .nhanh{display:none}.uqc-n.con .noi{border-left:3px solid var(--primary-color,#3166b3);padding-left:9px}.uqc-n .tac{flex:1 1 100%;display:flex}.uqc-n .tac .uqc-nut{flex:1}}";
    function napCss() { if (document.getElementById("sbUqcCss")) return; var s = document.createElement("style"); s.id = "sbUqcCss"; s.textContent = CSS; document.head.appendChild(s); }

    // hộp thông báo (chỉ 1 nút «Đã hiểu», có ✕ / Esc / bấm nền)
    function bao(noiDung) {
        var h = document.createElement("div"); h.className = "uqc-hop"; h.setAttribute("role", "alertdialog");
        h.innerHTML = "<div class='k' style='max-width:440px;height:auto'><div class='k-dau'><i class='fa fa-info-circle' aria-hidden='true'></i><span>Lưu ý</span><button type='button' class='x' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='k-than' style='white-space:pre-line;line-height:1.5'>" + esc(noiDung) + "</div><div class='k-chan'><button type='button' class='uqc-nut chinh uqc-ok'>Đã hiểu</button></div></div>";
        function tat() { document.removeEventListener("keydown", phim); h.remove(); }
        function phim(e) { if (e.key === "Escape") tat(); }
        document.addEventListener("keydown", phim);
        h.addEventListener("click", function (e) { if (e.target === h) tat(); });
        h.querySelector(".x").onclick = tat; h.querySelector(".uqc-ok").onclick = tat;
        document.body.appendChild(h); h.querySelector(".uqc-ok").focus();
    }
    var TT = { HL: ["hl", "Đang hiệu lực"], CHO: ["cho", "Chưa đến ngày"], MAT: ["mat", "Mất hiệu lực (cấp trên hết quyền)"], THUHOI: ["thuhoi", "Đã thu hồi"] };
    function quyenChu(q) { return (q & 4) ? "Chấm + kiểm tra / duyệt công" : "Chấm công"; }

    function ve(khung, o) {
        napCss();
        var S = { o: o, lichSu: false, d: null };
        khung.innerHTML = "<div class='uqc-rong'>Đang tải…</div>";
        function tai() {
            o.api("uq-ds", { DuAnId: o.duAnId, LichSu: S.lichSu ? 1 : 0 }).then(function (d) { S.d = d || {}; veLai(); },
                function (m) { khung.innerHTML = "<div class='uqc-rong'>" + esc(m) + "</div>"; });
        }
        function veLai() {
            var d = S.d, toi = d.Toi || {}, cay = d.Cay || [], h = "<div class='uqc'>";
            h += "<div class='uqc-dau'><div class='t'>" +
                (toi.MyId ? "Bạn quản lý chấm công dự án này" + (toi.MyHetHan ? " đến <b>" + esc(ngay(toi.MyHetHan)) + "</b>" : "") + "." : (toi.LaCeo ? "CEO / quản trị: xem và thu hồi mọi uỷ quyền của dự án." : "Bạn đang xem cây uỷ quyền của dự án.")) +
                "<div class='phu'>" + (toi.Kenh === "QR" ? "Bạn dùng mã QR (không tài khoản): chỉ uỷ quyền cho 1 người lao động đang làm ở dự án."
                    : "Đăng nhập tài khoản: uỷ quyền cho bất kỳ ai trong Thông tin nhân sự. Người nhận có tài khoản thì chấm như người quản lý; không có tài khoản thì quét mã QR dự án.") +
                (toi.LyDoKhong && toi.MyId ? "<br>" + esc(toi.LyDoKhong) : "") + "</div></div>" +
                (toi.CoTheUyQuyen ? "<button type='button' class='uqc-nut chinh uqc-moi'><i class='fa fa-user-plus' aria-hidden='true'></i> Uỷ quyền chấm công</button>" : "") + "</div>";
            h += "<label class='uqc-loc'><input type='checkbox' class='uqc-ls'" + (S.lichSu ? " checked" : "") + "> Xem cả uỷ quyền đã thu hồi / hết hạn</label>";
            h += "<div class='uqc-h'>Ai uỷ quyền cho ai</div><div class='uqc-cay'>" + veCay(cay) + "</div>";
            var lc = d.LuotCham || [];
            h += "<div class='uqc-h'>Lượt chấm của người được uỷ quyền (30 ngày)</div><div class='uqc-l'>" +
                (lc.length ? lc.map(function (x) {
                    return "<div class='d'><b>" + esc(x.NguoiCham) + "</b> " + esc(x.Loai === "VAO" ? "chấm VÀO cho" : x.Loai === "RA" ? "chấm RA cho" : x.NguoiDuocCham ? "chấm cho" : "") +
                        " " + esc(x.NguoiDuocCham || x.LyDo || "") + "<div class='phu'>" + esc(luc(x.ThoiGian)) + " · " + esc(x.UyQuyen) + "</div></div>";
                }).join("") : "<div class='uqc-rong'>Chưa có lượt chấm nào do người được uỷ quyền thực hiện.</div>") + "</div></div>";
            khung.innerHTML = h;
            var b = khung.querySelector(".uqc-moi"); if (b) b.onclick = moUyQuyen;
            khung.querySelector(".uqc-ls").onchange = function () { S.lichSu = this.checked; tai(); };
            khung.querySelectorAll("[data-thu]").forEach(function (n) { n.onclick = function () { thuHoi(n.dataset.thu, n.dataset.ten, n.dataset.toi === "1"); }; });
        }
        function veCay(cay) {
            if (!cay.length) return "<div class='uqc-rong'>Dự án chưa có người quản lý chấm công (CEO phân công ở tab «Phân công»).</div>";
            var theoId = {}, con = {}, goc = [];
            cay.forEach(function (x) { theoId[x.Id] = x; });
            cay.forEach(function (x) { if (x.ChaId && theoId[x.ChaId]) (con[x.ChaId] = con[x.ChaId] || []).push(x); else goc.push(x); });
            var h = "";
            function dong(x, tienTo, cuoi, cap) {
                var tt = TT[x.TinhTrang] || TT.HL, laGoc = !x.ChaId;
                h += "<div class='uqc-n" + (x.TinhTrang === "THUHOI" || x.TinhTrang === "MAT" ? " tat" : "") + (cap ? " con" : "") + "' style='--c:" + cap + "'>" +
                    (cap ? "<span class='nhanh' aria-hidden='true'>" + esc(tienTo + (cuoi ? "└─" : "├─")) + "</span>" : "") +
                    "<div class='noi'><span class='ten'>" + esc(x.HoTen) + "</span>" + (x.MaNV ? " <span class='phu'>(" + esc(x.MaNV) + ")</span>" : "") + (x.LaToi ? " <span class='uqc-chip goc'>Bạn</span>" : "") +
                    "<div>" + (laGoc ? "<span class='uqc-chip goc'>" + (x.MoiDuAn ? "CEO phân công · mọi dự án" : "CEO phân công") + "</span>" : "<span class='uqc-chip'>Cấp " + esc(x.Cap) + "</span>") +
                    "<span class='uqc-chip " + tt[0] + "'>" + tt[1] + "</span>" +
                    "<span class='uqc-chip'>" + (x.TaiKhoan ? "Tài khoản " + esc(x.TaiKhoan) : "Quét mã QR" + (x.DaKhoaDT ? " · đã xác nhận ĐT" : " · chưa xác nhận ĐT")) + "</span>" +
                    (laGoc ? "" : "<span class='uqc-chip'>" + quyenChu(x.Quyen) + "</span>") + "</div>" +
                    "<div class='phu'>" + (laGoc ? "Giao " + esc(luc(x.NgayCap)) + (x.NguoiCap ? " bởi " + esc(x.NguoiCap) : "")
                        : "Uỷ quyền bởi " + esc(x.NguoiCap) + " · " + esc(luc(x.NgayCap)) +
                          " · " + (x.HetHan ? "từ " + esc(ngay(x.HieuLucTu)) + " đến " + esc(ngay(x.HetHan)) : "vĩnh viễn")) +
                    (x.SoLuotCham ? " · đã chấm " + esc(x.SoLuotCham) + " lượt" : "") +
                    (x.TrangThai !== 1 && x.NgayThuHoi ? "<br>Thu hồi " + esc(luc(x.NgayThuHoi)) + (x.NguoiThuHoi ? " bởi " + esc(x.NguoiThuHoi) : "") + (x.LyDoThuHoi ? " — " + esc(x.LyDoThuHoi) : "") : "") +
                    (x.GhiChu ? "<br>Ghi chú: " + esc(x.GhiChu) : "") + "</div></div>" +
                    (x.CoTheThuHoi ? "<div class='tac'><button type='button' class='uqc-nut do' data-thu='" + esc(x.Id) + "' data-ten='" + esc(x.HoTen) + "' data-toi='" + (x.LaToi ? 1 : 0) + "'>" +
                        (x.LaToi ? "<i class='fa fa-undo' aria-hidden='true'></i> Trả lại" : "<i class='fa fa-user-times' aria-hidden='true'></i> Thu hồi") + "</button></div>" : "") + "</div>";
                var cs = con[x.Id] || [];
                cs.forEach(function (c, i) { dong(c, cap ? tienTo + (cuoi ? "   " : "│  ") : "", i === cs.length - 1, cap + 1); });
            }
            goc.forEach(function (x) { dong(x, "", true, 0); });
            return h;
        }
        function thuHoi(id, ten, laToi) {
            var hoi = o.hoi;
            hoi((laToi ? "Trả lại quyền chấm công được uỷ quyền?" : "Thu hồi uỷ quyền chấm công của " + ten + "?") + "\nNhững người " + ten + " đã uỷ quyền tiếp (cấp dưới) cũng bị thu hồi. Công đã chấm giữ nguyên.\nLý do (không bắt buộc):",
                laToi ? "Trả lại" : "Thu hồi", true, "").then(function (lyDo) {
                if (lyDo === null || lyDo === false) return;
                o.api("uq-thuhoi", { DuAnId: o.duAnId, Id: id, LyDo: lyDo || null }).then(function (r) { o.thongBao("Đã thu hồi " + ((r && r.SoThuHoi) || 0) + " uỷ quyền."); tai(); }, function (m) { o.thongBao(m, true); });
            });
        }
        function moUyQuyen() {
            var toi = (S.d && S.d.Toi) || {}, laQr = toi.Kenh === "QR", chon = {}, hen = null;   // chon: NhanSuId -> HoTen (QR = 1 người; đăng nhập = chọn NHIỀU người)
            var hop = document.createElement("div"); hop.className = "uqc-hop"; hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true");
            hop.innerHTML = "<div class='k'><div class='k-dau'><i class='fa fa-user-plus' aria-hidden='true'></i><span>Uỷ quyền chấm công" + (S.d.DuAn ? " — " + esc(S.d.DuAn.MaDuAn) : "") + "</span><button type='button' class='x' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
                "<div class='k-than'>" +
                "<div><label class='n'>" + (laQr ? "Người lao động trong dự án (chọn 1 người)" : "Người nhận — gõ tìm, tick chọn NHIỀU người (Thông tin nhân sự)") + "</label>" +
                "<input type='text' class='uqc-q' placeholder='" + (laQr ? "Lọc theo tên…" : "Tên, mã NV, CCCD hoặc SĐT (≥ 2 ký tự)…") + "' autocomplete='off'></div>" +
                "<div class='uqc-ds'><div class='uqc-rong'>" + (laQr ? "Đang tải…" : "Nhập tên để tìm người.") + "</div></div>" +
                "<div class='uqc-2'><div><label class='n'>Từ ngày</label><input type='date' class='uqc-tu' data-no-vi value='" + homNay() + "' min='" + homNay() + "'></div>" +
                "<div><label class='n'>Đến ngày</label><input type='date' class='uqc-den' data-no-vi value='" + (toi.MyHetHan && toi.MyHetHan < homNay(30) ? toi.MyHetHan : homNay(30)) + "' min='" + homNay() + "'" + (toi.MyHetHan ? " max='" + toi.MyHetHan + "'" : "") + "></div></div>" +
                "<div class='uqc-chon'><label><input type='checkbox' class='uqc-vv'" + (toi.MyHetHan ? " disabled" : "") + "> Vĩnh viễn (đến khi thu hồi)</label>" +
                ((toi.Quyen & 4) ? "<label><input type='checkbox' class='uqc-duyet' checked> Cho kiểm tra / duyệt công</label>" : "") + "</div>" +
                (toi.MyHetHan ? "<div class='uqc-luu'>Uỷ quyền của bạn hết hạn " + esc(ngay(toi.MyHetHan)) + " — người nhận không thể có hạn dài hơn.</div>" : "") +
                "<div><label class='n'>Ghi chú</label><input type='text' class='uqc-gc' maxlength='300' placeholder='VD: chấm thay khi tôi đi công tác'></div>" +
                "<div class='uqc-luu'>Người nhận chấm công như người quản lý chấm công dự án; có thể uỷ quyền tiếp cho người khác (không vượt thời hạn của mình). Mọi lượt chấm ghi rõ người chấm + chuỗi uỷ quyền.</div>" +
                "</div><div class='k-chan'><button type='button' class='uqc-nut uqc-huy'>Huỷ</button><button type='button' class='uqc-nut chinh uqc-ok' disabled>Uỷ quyền</button></div></div>";
            document.body.appendChild(hop);
            function dong() { document.removeEventListener("keydown", esc1); hop.remove(); }
            function esc1(e) { if (e.key === "Escape") dong(); }
            document.addEventListener("keydown", esc1);
            hop.addEventListener("click", function (e) { if (e.target === hop) dong(); });
            hop.querySelector(".x").onclick = dong; hop.querySelector(".uqc-huy").onclick = dong;
            var oQ = hop.querySelector(".uqc-q"), oDs = hop.querySelector(".uqc-ds"), nOk = hop.querySelector(".uqc-ok"), oVv = hop.querySelector(".uqc-vv"), oDen = hop.querySelector(".uqc-den");
            oVv.onchange = function () { oDen.disabled = this.checked; };
            var tatCa = [];
            function demChon() { var n = Object.keys(chon).length; nOk.disabled = !n; nOk.textContent = laQr ? "Uỷ quyền" : (n ? "Uỷ quyền " + n + " người" : "Uỷ quyền"); }
            function veDs(ds) {
                if (!ds.length) { oDs.innerHTML = "<div class='uqc-rong'>Không tìm thấy người phù hợp.</div>"; return; }
                oDs.innerHTML = ds.map(function (x) {
                    var khoa = x.DaCoQuyen === 1, lt = laQr ? "radio" : "checkbox";
                    return "<label class='" + (khoa ? "khoa" : "") + "'><input type='" + lt + "' name='uqcNg' value='" + esc(x.NhanSuId) + "' data-ten='" + esc(x.HoTen) + "'" + (khoa ? " disabled" : "") + (chon[x.NhanSuId] ? " checked" : "") + ">" +
                        "<span><b>" + esc(x.HoTen) + "</b>" + (x.MaNV ? " (" + esc(x.MaNV) + ")" : "") +
                        "<br><span class='phu'>" + [x.TaiKhoan ? "Có tài khoản " + x.TaiKhoan : "Không tài khoản — chấm bằng mã QR", x.TrongDuAn ? "Đang làm ở dự án" + (x.VaiTro ? " · " + x.VaiTro : "") : "Ngoài dự án", x.PhongBan, x.SDT3 ? "SĐT " + x.SDT3 : "",
                            khoa ? "Đã có quyền chấm công dự án này" : (!x.TaiKhoan && !x.DuDinhDanh ? "Hồ sơ thiếu SĐT / CCCD — cần bổ sung để xác nhận khi quét mã" : "")].filter(Boolean).map(esc).join(" · ") + "</span></span></label>";
                }).join("");
                oDs.querySelectorAll("input[name=uqcNg]").forEach(function (r) {
                    r.onchange = function () {
                        if (laQr) { chon = {}; chon[this.value] = this.getAttribute("data-ten"); }         // QR: 1 người lao động
                        else if (this.checked) chon[this.value] = this.getAttribute("data-ten"); else delete chon[this.value];   // đăng nhập: nhiều người
                        demChon();
                    };
                });
                demChon();
            }
            function tim() {
                var t = oQ.value.trim();
                if (laQr) { var k = t.toLowerCase(); veDs(tatCa.filter(function (x) { return !k || sbCo((x.HoTen || ""), k) || sbCo((x.MaNV || ""), k); })); return; }
                if (t.length < 2) { oDs.innerHTML = "<div class='uqc-rong'>Nhập ít nhất 2 ký tự để tìm.</div>"; return; }
                o.api("uq-tim", { DuAnId: o.duAnId, Q: t }).then(function (ds) { if (oQ.value.trim() === t) veDs(ds || []); }, function (m) { oDs.innerHTML = "<div class='uqc-rong'>" + esc(m) + "</div>"; });
            }
            oQ.oninput = function () { clearTimeout(hen); hen = setTimeout(tim, laQr ? 0 : 350); };
            if (laQr) o.api("uq-tim", { DuAnId: o.duAnId, Q: "" }).then(function (ds) { tatCa = ds || []; tim(); }, function (m) { oDs.innerHTML = "<div class='uqc-rong'>" + esc(m) + "</div>"; });
            setTimeout(function () { oQ.focus(); }, 30);
            nOk.onclick = function () {
                var ids = Object.keys(chon); if (!ids.length) return;
                var vv = oVv.checked, tu = hop.querySelector(".uqc-tu").value, den = oDen.value, cbD = hop.querySelector(".uqc-duyet");
                if (!vv && !den) { o.thongBao("Chọn ngày hết hạn, hoặc tích «Vĩnh viễn».", true); return; }
                nOk.disabled = true; nOk.textContent = "Đang uỷ quyền…";
                var chung = { DuAnId: o.duAnId, HieuLucTu: tu, HetHan: vv ? null : den, VinhVien: vv ? 1 : 0, Quyen: cbD && cbD.checked ? 6 : 2, GhiChu: hop.querySelector(".uqc-gc").value || null };
                var i = 0, ok = 0, loi = [], nhac = [], cuoi = null;
                (function tiep() {
                    if (i >= ids.length) {
                        dong();
                        o.thongBao(loi.length ? ("Đã uỷ quyền " + ok + "/" + ids.length + " người" + (loi.length ? "; chưa được: " + loi.join(", ") : "")) : (ids.length > 1 ? "Đã uỷ quyền " + ok + " người." : "Đã uỷ quyền: " + ((cuoi && cuoi.Chuoi) || "") + (cuoi && cuoi.HetHan ? " (đến " + ngay(cuoi.HetHan) + ")" : " (vĩnh viễn)")), !!loi.length);
                        if (nhac.length) bao(nhac.slice(0, 3).join("\n\n"));
                        tai(); return;
                    }
                    var id = ids[i++], ten = chon[id];
                    o.api("uq-cap", { DuAnId: chung.DuAnId, NhanSuId: id, HieuLucTu: chung.HieuLucTu, HetHan: chung.HetHan, VinhVien: chung.VinhVien, Quyen: chung.Quyen, GhiChu: chung.GhiChu }).then(function (r) {
                        ok++; cuoi = r;
                        if (r.GhiChuHan) nhac.push(r.GhiChuHan);
                        if (!r.CoTaiKhoan) nhac.push((ten || "Người nhận") + " không có tài khoản: quét mã QR chấm công của dự án, xác nhận SĐT + 4 số cuối CCCD rồi bấm «Điểm danh / Duyệt»." + (r.DuDinhDanh ? "" : " Hồ sơ đang thiếu SĐT / CCCD — bổ sung trong Thông tin nhân sự trước."));
                        tiep();
                    }, function () { loi.push(ten || id); tiep(); });
                })();
            };
        }
        tai();
    }
    window.SBUyQuyenCC = { ve: ve };
})();

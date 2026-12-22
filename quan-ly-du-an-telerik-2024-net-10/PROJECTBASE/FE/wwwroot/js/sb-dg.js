/* ===== Đánh giá hiệu quả công việc (điểm Hhq) — giai đoạn 2 =====
   SBDG.congViec(host, congViecId)   — tab "Điểm hiệu quả" trong popup công việc
   SBDG.caNhan(host, { taiKhoanId }) — màn "Hiệu quả của tôi" (trong Công việc cá nhân)
   SBDG.mo(congViecId, tieuDe)       — mở khối đánh giá của 1 việc trong hộp thoại
   SBDG.nhom(host, { onChon })       — bảng điểm kỳ của nhóm (mình + cấp dưới; quản trị: mọi người)
   SBDG.trang(host)                  — khối gộp 2 tab con "Của tôi" / "Nhóm của tôi" (tab QuanLyCongViec, trang chủ)
   Gọi FE /QuanLyCongViec/DanhGiaApi/{chitiet|luu|canhan|nhom} → BE api/quanlycongviec/danhgia-*.
   Ai được làm gì (đề xuất/chốt độ khó, báo vướng, điều chỉnh, phúc khảo) do SP quyết định;
   màn hình chỉ hiện nút theo cờ CoThe* trả về. */
(function (w, d) {
    "use strict";
    if (w.SBDG) return;
    var BE = w.SBDG_BE || "/QuanLyCongViec/DanhGiaApi/";
    var NGUON = { XACNHAN: "người xác nhận việc", KIEMTRA: "người kiểm tra", LOG: "người bấm hoàn thành", QUANLY: "quản lý trực tiếp", QL_NHIEU: "quản lý (nhiều)", DANHGIA: "chỉ định khi đánh giá" };
    var VAITRO = { NGUOILAM: "Bạn là người thực hiện", QUYETDINH: "Bạn là người quyết định", XEM: "Chỉ xem" };
    var PK_ST = { 0: "Chờ xử lý", 1: "Chấp nhận", 2: "Không chấp nhận", 3: "Đã rút" };
    var NHOM = { GIOCONG: "Theo giờ công", DUYETVIEC: "Người duyệt việc", NGAYCONG: "Theo ngày công" };

    /* ---------- tiện ích ---------- */
    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]; }); }
    function num(n) { return Number(n) || 0; }
    function f(n, k) { return n == null || n === "" ? "—" : num(n).toLocaleString("vi-VN", { minimumFractionDigits: k || 0, maximumFractionDigits: k == null ? 2 : k }); }
    function h(n) { return n == null ? "—" : f(n, 1) + "h"; }
    function k2(n) { return n == null ? "—" : num(n).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); }
    function dmy(s) { if (!s) return ""; var x = String(s).substring(0, 10).split("-"); return x.length === 3 ? x[2] + "/" + x[1] + "/" + x[0] : s; }
    function pad(n) { return (n < 10 ? "0" : "") + n; }
    function ym(dt) { return dt.getFullYear() + "-" + pad(dt.getMonth() + 1); }
    function lastDay(v) { var p = v.split("-"), t = new Date(+p[0], +p[1], 0); return v + "-" + pad(t.getDate()); }
    function same(a, b) { return String(a || "").toLowerCase() === String(b || "").toLowerCase(); }
    // BE có thể đổi chữ đầu thành thường (camelCase) — đưa mọi khóa về chữ đầu HOA cho thống nhất
    function norm(o) {
        if (Array.isArray(o)) return o.map(norm);
        if (o && typeof o === "object") { var r = {}; Object.keys(o).forEach(function (k) { r[k.charAt(0).toUpperCase() + k.slice(1)] = norm(o[k]); }); return r; }
        return o;
    }
    function post(ten, body) {
        return fetch(BE + ten, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body || {}) })
            .then(function (r) { if (!r.ok) throw new Error("Không gọi được máy chủ (" + r.status + ")."); return r.json(); })
            .then(function (r) {
                r = norm(r);
                if (r && r.Success === false) throw new Error(r.Message || "Có lỗi xảy ra.");
                var x = (r && r.Result != null) ? r.Result : r;
                if (x && x.Status === false) throw new Error(x.Message || "Có lỗi xảy ra.");
                return x && x.Data !== undefined && x.ThongTin === undefined && x.CongViec === undefined && x.Ky === undefined ? x.Data : x;
            });
    }
    function ok(m) { if (typeof w.showSuccessNotify === "function") w.showSuccessNotify(m); }
    function err(m) { if (typeof w.showErrorNotify === "function") w.showErrorNotify(m); else alert(m); }
    function ask(msg, yes) { if (typeof w.confirmDialogYesNo === "function") w.confirmDialogYesNo(msg, "Xác nhận", yes, "Đồng ý", "Hủy"); else if (confirm(msg)) yes(); }

    function modal(title, render) {
        var wrap = d.createElement("div"); wrap.className = "sbdg";
        wrap.innerHTML = "<div class='sbdg-modal' role='dialog' aria-modal='true'><div class='sbdg-modal-box'>" +
            "<div class='sbdg-modal-head'><i class='fas fa-star-half-alt' style='color:var(--dg-pri)' aria-hidden='true'></i><h5>" + esc(title) + "</h5><button type='button' aria-label='Đóng'>×</button></div>" +
            "<div class='sbdg-modal-body'></div></div></div>";
        d.body.appendChild(wrap);
        var m = wrap.firstChild, body = wrap.querySelector(".sbdg-modal-body");
        function close() { wrap.remove(); d.removeEventListener("keydown", onKey); if (render && render.onClose) render.onClose(); }
        function onKey(e) { if (e.key === "Escape") close(); }
        d.addEventListener("keydown", onKey);
        m.addEventListener("click", function (e) { if (e.target === m) close(); });
        wrap.querySelector(".sbdg-modal-head button").addEventListener("click", close);
        return { body: body, close: close };
    }

    /* =====================================================================
       KHỐI ĐÁNH GIÁ 1 VIỆC
       ===================================================================== */
    function congViec(host, id, opt) {
        if (!host || !id) return;
        opt = opt || {};
        host.classList.add("sbdg");
        host.innerHTML = "<div class='sbdg-load'><i class='fas fa-spinner fa-spin'></i> Đang tải điểm hiệu quả…</div>";
        function tai() {
            post("chitiet", { CongViecId: id }).then(ve).catch(function (e) { host.innerHTML = "<div class='sbdg-err'>" + esc(e.message) + "</div>"; });
        }
        function luu(body, thongBao) {
            body.CongViecId = id;
            return post("luu", body).then(function (x) { ok(thongBao || "Đã lưu."); ve(x); if (opt.onChange) opt.onChange(); })
                .catch(function (e) { err(e.message); });
        }
        function ve(x) {
            var t = x && x.ThongTin, pks = (x && x.PhucKhao) || [];
            if (!t) { host.innerHTML = "<div class='sbdg-empty'>Không có dữ liệu đánh giá.</div>"; return; }
            var html = [];
            html.push("<div class='sbdg-head'>" +
                "<span><i class='far fa-user'></i> Người làm: <b>" + esc(t.NguoiLam || "—") + "</b></span>" +
                "<span><i class='fas fa-user-check'></i> Người quyết định: <b>" + esc(t.NguoiQuyetDinh || "—") + "</b>" +
                (t.NguonQuyetDinh ? " <span class='mut'>(" + esc(NGUON[t.NguonQuyetDinh] || t.NguonQuyetDinh) + ")</span>" : "") + "</span>" +
                "<span class='sbdg-role'>" + esc(VAITRO[t.VaiTro] || "") + "</span></div>");
            if (t.IsKhoa) html.push("<div class='sbdg-alert info'><i class='fas fa-lock'></i><span>Điểm đã khóa theo kỳ đánh giá đã chốt — chỉ xem.</span></div>");
            if (t.IsSaiThamQuyen && !t.IsXacNhanThamQuyen) html.push("<div class='sbdg-alert bad'><i class='fas fa-user-shield'></i><span>Việc được bấm hoàn thành bởi người không thuộc chuỗi quản lý (hoặc tự hoàn thành). Hệ số thưởng tiến độ/chất lượng bị giữ ở 1,00 cho đến khi người quyết định xác nhận.</span></div>");
            if (t.SoPhucKhaoCho > 0) html.push("<div class='sbdg-alert'><i class='fas fa-balance-scale'></i><span>Đang có phúc khảo chờ xử lý.</span></div>");

            /* --- điểm --- */
            if (t.IsHoanThanh) {
                var tre = num(t.SoNgayTre);
                html.push("<div class='sbdg-card'><h4><i class='fas fa-star'></i>Điểm hiệu quả (Hhq)</h4><div class='sbdg-score'>" +
                    "<div class='sbdg-big num'>" + f(t.Hhq, 1) + "<small>giờ hiệu quả</small></div>" +
                    "<div class='sbdg-formula'>" +
                    "<span class='sbdg-chip' title='w1×Hđm + w2×Htt'>Nền <b class='num'>" + f(t.Base, 1) + "</b></span><span class='sbdg-x'>×</span>" +
                    chip("K khó", t.KKho == null ? 1 : t.KKho) + "<span class='sbdg-x'>×</span>" +
                    chip("K tiến độ", t.KTienDo) + "<span class='sbdg-x'>×</span>" +
                    chip("K chất lượng", t.KChatLuong) + "</div></div>" +
                    "<div class='sbdg-grid' style='margin-top:12px'>" +
                    kv("Giờ dự kiến (Hđm)", h(t.Hdm)) + kv("Giờ thực tế (Htt)", h(t.GioDaDung)) +
                    kv("Ngày nộp", dmy(t.NgayNop) || "—") + kv("Hạn", dmy(t.DuKienDenNgay) || "—") +
                    kv("Tiến độ", t.IsSom ? "<span class='ok'>Sớm hạn</span>" : (tre > 0 ? "<span class='bad'>Trễ " + tre + " ngày làm việc</span>" : "Đúng hạn") + (t.IsBaoVuong ? " <span class='mut'>(có báo vướng)</span>" : "")) +
                    kv("Lỗi nặng / TB / nhẹ", f(t.SoLoiNang) + " / " + f(t.SoLoiTB) + " / " + f(t.SoLoiNhe)) +
                    kv("Lần trả về", f(t.SoLanTraVe)) +
                    kv("Điều chỉnh của QL", t.DieuChinhQL == null ? "—" : (num(t.DieuChinhQL) > 0 ? "+" : "") + k2(t.DieuChinhQL)) +
                    "</div>" +
                    (t.W2 > 0 ? "<p class='sbdg-note'>Công thức nền: " + f(t.W1) + "×Hđm + " + f(t.W2) + "×Htt (Htt tính tối đa " + h(t.HttTinh) + ").</p>" : "<p class='sbdg-note'>Nền = giờ dự kiến được duyệt (không có giờ dự kiến thì lấy giờ thực tế).</p>") +
                    "</div>");
            } else {
                var tl = t.TyLeDung == null ? null : num(t.TyLeDung), mau = tl == null ? "" : (tl >= 1 ? "bad" : (t.IsCanhBaoVang ? "warn" : ""));
                html.push("<div class='sbdg-card'><h4><i class='fas fa-hourglass-half'></i>Tiến độ giờ công<span class='sp'></span><span class='mut num' style='font-weight:600'>Hhq dự kiến " + f(t.HhqDuKien, 1) + "</span></h4>" +
                    (t.Hdm ? "<div class='sbdg-bar " + mau + "'><span style='width:" + Math.min(100, Math.round((tl || 0) * 100)) + "%'></span><em style='left:" + Math.round(num(t.NguongVang) * 100) + "%' title='Ngưỡng cảnh báo vàng'></em></div>" +
                        "<div class='sbdg-note'>Đã dùng <b>" + h(t.GioDaDung) + "</b> / dự kiến <b>" + h(t.Hdm) + "</b> (" + f((tl || 0) * 100, 0) + "%). Hạn " + (dmy(t.DuKienDenNgay) || "—") + ".</div>"
                        : "<div class='sbdg-note'>Việc chưa có giờ dự kiến — điểm sẽ lấy theo giờ thực tế (" + h(t.GioDaDung) + ").</div>") +
                    (t.IsCanhBaoVang ? "<div class='sbdg-alert' style='margin:10px 0 0'><i class='fas fa-exclamation-triangle'></i><span>Đã dùng từ " + f(num(t.NguongVang) * 100, 0) + "% giờ dự kiến. Nếu đang vướng, hãy <b>Báo vướng</b> để không bị trừ hệ số tiến độ.</span></div>" : "") +
                    "<p class='sbdg-note'>Hhq dự kiến = nền × K khó; hệ số tiến độ và chất lượng được tính khi việc hoàn thành.</p></div>");
            }

            /* --- độ khó --- */
            var dk = "<div class='sbdg-card'><h4><i class='fas fa-mountain'></i>Độ khó<span class='sp'></span><span class='num'>K = " + k2(t.KKho == null ? 1 : t.KKho) + "</span></h4>";
            dk += "<div class='sbdg-grid'>" +
                kv("Đã chốt", t.NgayChotKKho ? k2(t.KKho) + " · " + esc(t.NguoiChotKKho) + " · " + dmy(t.NgayChotKKho) : "<span class='mut'>Chưa chốt (mặc định 1,00)</span>") +
                kv("Người làm đề xuất", t.KKhoDeXuat != null ? k2(t.KKhoDeXuat) + " · " + dmy(t.NgayDeXuatKKho) : "<span class='mut'>Chưa đề xuất</span>") + "</div>";
            if (t.LyDoDeXuatKKho) dk += "<p class='sbdg-note'>Lý do đề xuất: " + esc(t.LyDoDeXuatKKho) + "</p>";
            if (t.CoTheDeXuatKKho) dk += formSo("dexuat", "Đề xuất (1 lần)", t.KKhoMin, t.KKhoMax, 0.05, t.KKhoMin, "Lý do: việc khó ở điểm nào…");
            if (t.CoTheChotKKho) dk += formSo("chot", "Chốt độ khó", t.KKhoMin, t.KKhoMax, 0.05, t.KKhoDeXuat != null ? t.KKhoDeXuat : (t.KKho == null ? 1 : t.KKho), "Ghi chú (không bắt buộc)");
            dk += "<p class='sbdg-note'>Khoảng " + k2(t.KKhoMin) + " – " + k2(t.KKhoMax) + ". Người làm đề xuất 1 lần trước khi hoàn thành; người quyết định chốt.</p></div>";
            html.push(dk);

            /* --- báo vướng --- */
            if (t.IsBaoVuong || t.CoTheBaoVuong) {
                var bv = "<div class='sbdg-card'><h4><i class='fas fa-hand-paper'></i>Báo vướng</h4>";
                if (t.IsBaoVuong) bv += "<div class='sbdg-note' style='margin:0'><b>" + dmy(t.NgayBaoVuong) + "</b> — " + esc(t.NoiDungBaoVuong || "") + "</div><p class='sbdg-note'>Đã báo vướng: hệ số tiến độ không thấp hơn mức đúng hạn.</p>";
                else bv += "<div class='sbdg-form' data-f='baovuong'><textarea class='sbdg-in' maxlength='1000' placeholder='Vướng ở đâu, cần ai hỗ trợ…'></textarea><button type='button' class='sbdg-btn pri'><i class='fas fa-paper-plane'></i>Báo vướng</button></div>";
                html.push(bv + "</div>");
            }

            /* --- điều chỉnh chất lượng / thẩm quyền (người quyết định) --- */
            if (t.CoTheDieuChinh || t.CoTheXacNhanTQ) {
                var dc = "<div class='sbdg-card'><h4><i class='fas fa-sliders-h'></i>Đánh giá của người quyết định</h4>";
                if (t.CoTheDieuChinh) {
                    var buoc = [], mx = num(t.DieuChinhMax) || 0.1;
                    for (var v = -mx; v <= mx + 1e-9; v += 0.05) buoc.push(Math.round(v * 100) / 100);
                    dc += "<div class='sbdg-form' data-f='dieuchinh'><label class='mut' style='align-self:center;margin:0'>Điều chỉnh K chất lượng</label><select class='sbdg-in w-num'>" +
                        buoc.map(function (b) { return "<option value='" + b + "'" + (Math.abs(b - num(t.DieuChinhQL)) < 0.001 ? " selected" : "") + ">" + (b > 0 ? "+" : "") + k2(b) + "</option>"; }).join("") +
                        "</select><input class='sbdg-in grow' maxlength='500' placeholder='Lý do (bắt buộc khi khác 0)' value='" + esc(t.LyDoDieuChinh || "") + "'><button type='button' class='sbdg-btn pri'><i class='fas fa-check'></i>Lưu</button></div>";
                    if (t.NguoiDieuChinhQL) dc += "<p class='sbdg-note'>Lần chỉnh gần nhất: " + esc(t.NguoiDieuChinhQL) + " · " + dmy(t.NgayDieuChinhQL) + "</p>";
                }
                if (t.CoTheXacNhanTQ) dc += "<div class='sbdg-form'><button type='button' class='sbdg-btn' data-f='xntq'><i class='fas fa-user-shield'></i>Xác nhận kết quả hoàn thành hợp lệ</button></div>";
                html.push(dc + "</div>");
            }

            /* --- phúc khảo --- */
            if (t.IsHoanThanh || pks.length) {
                var pk = "<div class='sbdg-card'><h4><i class='fas fa-balance-scale'></i>Phúc khảo</h4>";
                if (!pks.length) pk += "<div class='sbdg-note' style='margin:0'>Chưa có phúc khảo.</div>";
                pks.forEach(function (p) {
                    pk += "<div class='sbdg-pk' data-pk='" + esc(p.Id) + "'><div class='sbdg-pk-top'><span class='sbdg-st s" + p.TrangThai + "'>" + esc(PK_ST[p.TrangThai] || "") + "</span><b>" + esc(p.NguoiGui) + "</b><span>" + dmy(p.NgayTao) + "</span>" +
                        (p.HhqLucGui != null ? "<span>Hhq lúc gửi " + f(p.HhqLucGui, 1) + (p.HhqSauXuLy != null ? " → " + f(p.HhqSauXuLy, 1) : "") + "</span>" : "") + "</div>" +
                        "<p>" + esc(p.NoiDung) + "</p>" +
                        (p.KetLuan ? "<div class='kl'><b>" + esc(p.NguoiXuLy || "") + "</b> · " + dmy(p.NgayXuLy) + ": " + esc(p.KetLuan) + "</div>" : "") +
                        (p.CoTheRut ? "<div class='sbdg-form'><button type='button' class='sbdg-btn sm ghost' data-f='rut'><i class='fas fa-undo'></i>Rút phúc khảo</button></div>" : "") +
                        (p.CoTheXuLy ? "<div class='sbdg-form' data-f='xuly'>" +
                            "<label class='mut' style='align-self:center;margin:0'>K khó mới</label><input type='number' class='sbdg-in w-num' data-k='kkho' min='" + t.KKhoMin + "' max='" + t.KKhoMax + "' step='0.05' placeholder='giữ'>" +
                            "<label class='mut' style='align-self:center;margin:0'>Điều chỉnh CL</label><input type='number' class='sbdg-in w-num' data-k='dc' min='-" + t.DieuChinhMax + "' max='" + t.DieuChinhMax + "' step='0.05' placeholder='giữ'>" +
                            "<textarea class='sbdg-in' maxlength='2000' placeholder='Kết luận phúc khảo (bắt buộc)'></textarea>" +
                            "<button type='button' class='sbdg-btn pri' data-kq='1'><i class='fas fa-check'></i>Chấp nhận</button><button type='button' class='sbdg-btn' data-kq='2'><i class='fas fa-times'></i>Không chấp nhận</button></div>" : "") +
                        "</div>";
                });
                if (t.CoThePhucKhao) pk += "<div class='sbdg-form' data-f='phuckhao'><textarea class='sbdg-in' maxlength='2000' placeholder='Bạn thấy điểm chưa đúng ở đâu? (độ khó, lỗi bị tính, tiến độ…)'></textarea><button type='button' class='sbdg-btn pri'><i class='fas fa-paper-plane'></i>Gửi phúc khảo</button></div>" +
                    "<p class='sbdg-note'>Gửi trong " + f(t.SoNgayPhucKhao) + " ngày kể từ khi hoàn thành; người quyết định sẽ xem xét.</p>";
                else if (t.VaiTro === "NGUOILAM" && t.IsHoanThanh && !t.SoPhucKhaoCho && !t.IsKhoa) pk += "<p class='sbdg-note'>Đã quá hạn phúc khảo (" + f(t.SoNgayPhucKhao) + " ngày sau hoàn thành).</p>";
                html.push(pk + "</div>");
            }
            host.innerHTML = html.join("");
            gan(t);
        }
        function chip(ten, v) { var c = v == null ? "" : (num(v) > 1.0001 ? " up" : (num(v) < 0.9999 ? " down" : "")); return "<span class='sbdg-chip" + c + "'>" + ten + " <b class='num'>" + k2(v) + "</b></span>"; }
        function kv(ten, v) { return "<div class='sbdg-kv'><small>" + ten + "</small><b>" + v + "</b></div>"; }
        function formSo(key, nut, mn, mx, buoc, gt, goiY) {
            return "<div class='sbdg-form' data-f='" + key + "'><input type='number' class='sbdg-in w-num' min='" + mn + "' max='" + mx + "' step='" + buoc + "' value='" + num(gt).toFixed(2) + "'>" +
                "<input class='sbdg-in grow' maxlength='500' placeholder='" + esc(goiY) + "'><button type='button' class='sbdg-btn pri'><i class='fas fa-check'></i>" + nut + "</button></div>";
        }
        function gan(t) {
            function on(sel, fn) { var el = host.querySelector(sel); if (el) el.addEventListener("click", fn); }
            on("[data-f='dexuat'] button", function () {
                var f0 = host.querySelector("[data-f='dexuat']"), v = parseFloat(f0.querySelector("input[type=number]").value), ly = f0.querySelector(".grow").value;
                ask("Mỗi việc chỉ đề xuất độ khó 1 lần. Gửi đề xuất K = " + k2(v) + "?", function () { luu({ HanhDong: "DEXUAT_KKHO", GiaTri: v, NoiDung: ly }, "Đã gửi đề xuất độ khó."); });
            });
            on("[data-f='chot'] button", function () {
                var f0 = host.querySelector("[data-f='chot']");
                luu({ HanhDong: "CHOT_KKHO", GiaTri: parseFloat(f0.querySelector("input[type=number]").value), NoiDung: f0.querySelector(".grow").value }, "Đã chốt độ khó.");
            });
            on("[data-f='baovuong'] button", function () {
                var nd = host.querySelector("[data-f='baovuong'] textarea").value.trim();
                if (!nd) { err("Cần ghi nội dung vướng mắc."); return; }
                luu({ HanhDong: "BAOVUONG", NoiDung: nd }, "Đã báo vướng.");
            });
            on("[data-f='dieuchinh'] button", function () {
                var f0 = host.querySelector("[data-f='dieuchinh']");
                luu({ HanhDong: "DIEUCHINH", GiaTri: parseFloat(f0.querySelector("select").value), NoiDung: f0.querySelector(".grow").value }, "Đã lưu điều chỉnh.");
            });
            on("[data-f='xntq']", function () { ask("Xác nhận việc này hoàn thành hợp lệ (mở lại hệ số thưởng)?", function () { luu({ HanhDong: "XACNHAN_TQ" }, "Đã xác nhận."); }); });
            on("[data-f='phuckhao'] button", function () {
                var nd = host.querySelector("[data-f='phuckhao'] textarea").value.trim();
                if (!nd) { err("Cần ghi nội dung phúc khảo."); return; }
                luu({ HanhDong: "PHUCKHAO_GUI", NoiDung: nd }, "Đã gửi phúc khảo.");
            });
            Array.prototype.forEach.call(host.querySelectorAll("[data-pk]"), function (box) {
                var pid = box.getAttribute("data-pk");
                var rut = box.querySelector("[data-f='rut']");
                if (rut) rut.addEventListener("click", function () { ask("Rút phúc khảo này?", function () { luu({ HanhDong: "PHUCKHAO_RUT", PhucKhaoId: pid }, "Đã rút phúc khảo."); }); });
                Array.prototype.forEach.call(box.querySelectorAll("[data-kq]"), function (b) {
                    b.addEventListener("click", function () {
                        var f0 = box.querySelector("[data-f='xuly']"), kl = f0.querySelector("textarea").value.trim();
                        if (!kl) { err("Cần ghi kết luận phúc khảo."); return; }
                        var kk = f0.querySelector("[data-k='kkho']").value, dcv = f0.querySelector("[data-k='dc']").value, kq = +b.getAttribute("data-kq");
                        luu({ HanhDong: "PHUCKHAO_XULY", PhucKhaoId: pid, GiaTri: kq, KKho: kq === 1 && kk !== "" ? parseFloat(kk) : null, DieuChinh: kq === 1 && dcv !== "" ? parseFloat(dcv) : null, NoiDung: kl },
                            kq === 1 ? "Đã chấp nhận phúc khảo." : "Đã trả lời phúc khảo.");
                    });
                });
            });
        }
        tai();
        return { reload: tai };
    }

    // onDong: gọi khi đóng hộp thoại mà có thay đổi (để màn gọi tải lại)
    function mo(id, tieuDe, onDong) {
        var doi = false;
        var m = modal(tieuDe || "Điểm hiệu quả công việc", { onClose: function () { if (doi && onDong) onDong(); } });
        congViec(m.body, id, { onChange: function () { doi = true; } });
        return m;
    }

    /* =====================================================================
       MÀN "HIỆU QUẢ CỦA TÔI"
       ===================================================================== */
    function caNhan(host, opt) {
        if (!host) return;
        opt = opt || {};
        if (host.__sbdg) { host.__sbdg.dat(opt.taiKhoanId); return host.__sbdg; }
        host.classList.add("sbdg");
        var now = new Date(), st = { tu: ym(now), den: ym(now), tk: opt.taiKhoanId || null, seq: 0, data: null };
        host.innerHTML =
            "<div class='sbdg-bar-top'><label>Từ tháng</label><input type='month' class='sbdg-in' data-k='tu' value='" + st.tu + "'>" +
            "<label>đến</label><input type='month' class='sbdg-in' data-k='den' value='" + st.den + "'>" +
            "<select class='sbdg-in' data-k='nguoi' hidden aria-label='Người được xem'></select><span class='sp'></span>" +
            "<button type='button' class='sbdg-btn' data-k='tai'><i class='fas fa-sync-alt'></i>Tải lại</button></div>" +
            "<div data-k='nd'></div>";
        var nd = host.querySelector("[data-k='nd']"), sel = host.querySelector("[data-k='nguoi']");
        host.querySelector("[data-k='tu']").addEventListener("change", function () { st.tu = this.value; if (st.den < st.tu) { st.den = st.tu; host.querySelector("[data-k='den']").value = st.den; } tai(); });
        host.querySelector("[data-k='den']").addEventListener("change", function () { st.den = this.value; if (st.den < st.tu) { st.tu = st.den; host.querySelector("[data-k='tu']").value = st.tu; } tai(); });
        sel.addEventListener("change", function () { st.tk = this.value || null; tai(); });
        host.querySelector("[data-k='tai']").addEventListener("click", tai);

        function tai() {
            if (!st.tu || !st.den) return;
            var my = ++st.seq;
            nd.innerHTML = "<div class='sbdg-load'><i class='fas fa-spinner fa-spin'></i> Đang tính điểm kỳ…</div>";
            post("canhan", { XemTaiKhoanId: st.tk, TuNgay: st.tu + "-01", DenNgay: lastDay(st.den) })
                .then(function (x) { if (my === st.seq) ve(x); })
                .catch(function (e) { if (my === st.seq) nd.innerHTML = "<div class='sbdg-err'>" + esc(e.message) + "</div>"; });
        }
        function ve(x) {
            st.data = x;
            var ds = x.NguoiXem || [];
            if (opt.onNguoiXem) opt.onNguoiXem(ds);
            if (ds.length > 1) {
                sel.hidden = false;
                sel.innerHTML = ds.map(function (p) { return "<option value='" + esc(p.TaiKhoanId) + "'" + (same(p.TaiKhoanId, x.XemTaiKhoanId) ? " selected" : "") + ">" + esc(p.HoTen || p.UserName) + (p.LaToi ? " (tôi)" : "") + "</option>"; }).join("");
            } else sel.hidden = true;
            var ky = x.Ky, cv = x.CongViec || [], dl = x.DangLam || [], pkc = x.PhucKhaoCho || [], html = [];

            if (pkc.length) {
                html.push("<div class='sbdg-card'><h4><i class='fas fa-balance-scale'></i>Phúc khảo chờ bạn xử lý<span class='sp'></span><span class='bad num'>" + pkc.length + "</span></h4><div class='sbdg-wrap'><table class='sbdg-tbl'><thead><tr><th>Công việc</th><th>Người gửi</th><th>Nội dung</th><th class='r'>Hhq</th><th>Ngày gửi</th></tr></thead><tbody>" +
                    pkc.map(function (p) { return "<tr data-cv='" + esc(p.CongViecId) + "' data-ten='" + esc(p.TenCongViec) + "'><td class='ten'>" + esc(p.TenCongViec) + "<small>" + esc(p.MaDuAn || "") + "</small></td><td data-l='Người gửi'>" + esc(p.NguoiGui) + "</td><td data-l='Nội dung'>" + esc(p.NoiDung) + "</td><td class='r num' data-l='Hhq'>" + f(p.HhqLucGui, 1) + "</td><td data-l='Ngày gửi'>" + dmy(p.NgayTao) + "</td></tr>"; }).join("") +
                    "</tbody></table></div></div>");
            }

            if (ky) {
                // 11/12/2026: số kỳ = điểm KPI đã tính (HR_DIEMTHANG) — cùng nguồn «Điểm đánh giá & KPI» + điểm tích luỹ
                html.push("<div class='sbdg-kpis'>" +
                    kpi("Điểm KPI", f(ky.Diem, 1), num(ky.SoThang) > 1 ? "bình quân " + f(ky.SoThang) + " tháng" : "điểm tháng") +
                    kpi("Xếp loại", "<span class='sbdg-grade " + esc(ky.XepLoai) + "'>" + esc(ky.XepLoai || "—") + "</span>", num(ky.SoThangChot) >= num(ky.SoThang) ? "đã chốt" : "chưa chốt kỳ") +
                    kpi("Giờ quy đổi KPI", f(ky.Hhq, 1), "tự làm × độ khó + giờ duyệt chia") +
                    kpi("Giờ chuẩn", f(ky.HChuan, 0), "8h × ngày làm việc") +
                    kpi("Hệ số giờ", k2(ky.HS), "giờ quy đổi ÷ giờ chuẩn") +
                    kpi("Điểm tích luỹ", f(ky.DiemTichLuy, 1), "giờ quy đổi × điểm ÷ 100") +
                    "</div>");
                html.push("<div class='sbdg-alert info'><i class='fas fa-info-circle'></i><span>Số liệu lấy từ điểm KPI tháng (cùng màn <a href='/ThongTinNhanSu/DiemDanhGia?tab=toi'>Điểm đánh giá &amp; KPI</a>). Tháng chưa tính KPI thì chưa có số.</span></div>");
            } else html.push("<div class='sbdg-alert info'><i class='fas fa-info-circle'></i><span>Chưa có điểm KPI cho người này trong kỳ (tháng chưa tính KPI).</span></div>");

            var canh = dl.filter(function (r) { return r.IsCanhBaoVang || r.IsQuaHan; });
            if (dl.length) {
                html.push("<div class='sbdg-card'><h4><i class='fas fa-hourglass-half'></i>Việc đang làm<span class='sp'></span>" + (canh.length ? "<span class='warn' style='font-size:12px'><i class='fas fa-exclamation-triangle'></i> " + canh.length + " việc cần chú ý</span>" : "") + "</h4><div class='sbdg-wrap'><table class='sbdg-tbl'><thead><tr><th>Công việc</th><th>Hạn</th><th class='r'>Đã dùng / dự kiến</th><th class='r'>K khó</th><th></th></tr></thead><tbody>" +
                    dl.map(function (r) {
                        var tl = r.TyLeDung == null ? null : num(r.TyLeDung);
                        return "<tr data-cv='" + esc(r.CongViecId) + "' data-ten='" + esc(r.TenCongViec) + "'><td class='ten'>" + esc(r.TenCongViec) + "<small>" + esc(r.MaDuAn || "") + "</small></td>" +
                            "<td data-l='Hạn'" + (r.IsQuaHan ? " class='bad'" : "") + ">" + (dmy(r.DuKienDenNgay) || "—") + "</td>" +
                            "<td class='r num' data-l='Đã dùng / dự kiến'>" + h(r.GioDaDung) + " / " + h(r.Hdm) + (tl != null ? " <span class='" + (tl >= 1 ? "bad" : (r.IsCanhBaoVang ? "warn" : "mut")) + "'>(" + f(tl * 100, 0) + "%)</span>" : "") + "</td>" +
                            "<td class='r num' data-l='K khó'>" + (r.KKho != null ? k2(r.KKho) : (r.KKhoDeXuat != null ? "<span class='mut' title='Đề xuất, chưa chốt'>" + k2(r.KKhoDeXuat) + "?</span>" : "—")) + "</td>" +
                            "<td data-l=''>" + (r.IsBaoVuong ? "<span class='sbdg-flag warn' title='Đã báo vướng'><i class='fas fa-hand-paper'></i></span>" : "") + (r.IsCanhBaoVang ? "<span class='sbdg-flag warn' title='Vượt ngưỡng cảnh báo vàng'><i class='fas fa-exclamation-triangle'></i></span>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div></div>");
            }

            html.push("<div class='sbdg-card'><h4><i class='fas fa-list-ol'></i>Bảng kê việc hoàn thành trong kỳ<span class='sp'></span><span class='mut num' style='font-weight:600'>" + cv.length + " việc</span></h4>" +
                (cv.length ? "<div class='sbdg-wrap'><table class='sbdg-tbl'><thead><tr><th>Công việc</th><th>Hoàn thành</th><th class='r'>Hđm</th><th class='r'>Htt</th><th class='r'>K khó</th><th class='r'>K tiến độ</th><th class='r'>K CL</th><th class='r'>Hhq</th><th>Người quyết định</th><th></th></tr></thead><tbody>" +
                    cv.map(function (r) {
                        return "<tr data-cv='" + esc(r.CongViecId) + "' data-ten='" + esc(r.TenCongViec) + "'><td class='ten'>" + esc(r.TenCongViec) + "<small>" + esc(r.MaDuAn || "") + "</small></td>" +
                            "<td data-l='Hoàn thành'>" + dmy(r.NgayHoanThanhDG) + (num(r.SoNgayTre) > 0 ? " <span class='bad'>(trễ " + r.SoNgayTre + ")</span>" : (r.IsSom ? " <span class='ok'>(sớm)</span>" : "")) + "</td>" +
                            "<td class='r num' data-l='Hđm'>" + f(r.Hdm, 1) + "</td><td class='r num' data-l='Htt'>" + f(r.Htt, 1) + "</td>" +
                            "<td class='r num' data-l='K khó'>" + k2(r.KKho) + "</td><td class='r num' data-l='K tiến độ'>" + k2(r.KTienDo) + "</td>" +
                            "<td class='r num' data-l='K CL'>" + k2(r.KChatLuong) + (num(r.SoLoi) ? " <span class='bad' title='Số lỗi'>·" + r.SoLoi + "</span>" : "") + "</td>" +
                            "<td class='r num' data-l='Hhq'><b>" + f(r.Hhq, 1) + "</b></td><td data-l='Người quyết định'>" + esc(r.NguoiQuyetDinh || "—") + "</td>" +
                            "<td data-l=''>" + (r.IsKhoa ? "<span class='sbdg-flag mut' title='Đã khóa'><i class='fas fa-lock'></i></span>" : "") +
                            (r.IsSaiThamQuyen ? "<span class='sbdg-flag bad' title='Hoàn thành chưa đúng thẩm quyền'><i class='fas fa-user-shield'></i></span>" : "") +
                            (r.PhucKhaoTrangThai != null ? "<span class='sbdg-st s" + r.PhucKhaoTrangThai + "' title='Phúc khảo'>" + esc(PK_ST[r.PhucKhaoTrangThai]) + "</span>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div><p class='sbdg-note'>Bấm vào một việc để xem cách tính, chỉnh độ khó hoặc gửi phúc khảo.</p>"
                    : "<div class='sbdg-empty'>Chưa có việc hoàn thành trong kỳ.</div>") + "</div>");

            nd.innerHTML = html.join("");
            Array.prototype.forEach.call(nd.querySelectorAll("tr[data-cv]"), function (tr) {
                tr.addEventListener("click", function () { mo(tr.getAttribute("data-cv"), tr.getAttribute("data-ten"), tai); });
            });
        }
        function kpi(ten, gt, ghi) { return "<div class='sbdg-kpi'><small>" + ten + "</small><b>" + gt + "</b>" + (ghi ? "<em>" + ghi + "</em>" : "") + "</div>"; }

        var api = {
            reload: tai,
            // ky = { tu: "yyyy-MM", den: "yyyy-MM" } (không bắt buộc) — mở đúng kỳ đang xem ở bảng nhóm
            dat: function (tk, ky) {
                var doi = false;
                if (ky && ky.tu && ky.den && (ky.tu !== st.tu || ky.den !== st.den)) {
                    st.tu = ky.tu; st.den = ky.den; doi = true;
                    host.querySelector("[data-k='tu']").value = st.tu; host.querySelector("[data-k='den']").value = st.den;
                }
                if (tk && !same(tk, st.tk)) { st.tk = tk; doi = true; }
                if (doi) tai();
            }
        };
        host.__sbdg = api;
        tai();
        return api;
    }

    /* =====================================================================
       TỔNG HỢP NHÓM — điểm kỳ của mình + cấp dưới (quản trị: mọi người)
       ===================================================================== */
    function nhom(host, opt) {
        if (!host) return;
        opt = opt || {};
        if (host.__sbdgNhom) return host.__sbdgNhom;
        host.classList.add("sbdg");
        var now = new Date(), st = { tu: ym(now), den: ym(now), seq: 0, rows: [], sap: "DiemTichLuy", tang: false, loc: "" };
        host.innerHTML =
            "<div class='sbdg-bar-top'><label>Từ tháng</label><input type='month' class='sbdg-in' data-k='tu' value='" + st.tu + "'>" +
            "<label>đến</label><input type='month' class='sbdg-in' data-k='den' value='" + st.den + "'>" +
            "<input type='search' class='sbdg-in grow' data-k='loc' placeholder='Tìm theo tên…' aria-label='Tìm người'><span class='sp'></span>" +
            "<button type='button' class='sbdg-btn' data-k='tai'><i class='fas fa-sync-alt'></i>Tải lại</button></div><div data-k='nd'></div>";
        var nd = host.querySelector("[data-k='nd']");
        host.querySelector("[data-k='tu']").addEventListener("change", function () { st.tu = this.value; if (st.den < st.tu) { st.den = st.tu; host.querySelector("[data-k='den']").value = st.den; } tai(); });
        host.querySelector("[data-k='den']").addEventListener("change", function () { st.den = this.value; if (st.den < st.tu) { st.tu = st.den; host.querySelector("[data-k='tu']").value = st.tu; } tai(); });
        host.querySelector("[data-k='loc']").addEventListener("input", function () { st.loc = this.value.trim().toLowerCase(); bang(); });
        host.querySelector("[data-k='tai']").addEventListener("click", tai);

        function tai() {
            if (!st.tu || !st.den) return;
            var my = ++st.seq;
            nd.innerHTML = "<div class='sbdg-load'><i class='fas fa-spinner fa-spin'></i> Đang tính điểm kỳ của nhóm…</div>";
            post("nhom", { TuNgay: st.tu + "-01", DenNgay: lastDay(st.den) })
                .then(function (x) { if (my !== st.seq) return; st.rows = (x && x.Ky) || []; ve(); })
                .catch(function (e) { if (my === st.seq) nd.innerHTML = "<div class='sbdg-err'>" + esc(e.message) + "</div>"; });
        }
        function ve() {
            var r = st.rows;
            if (!r.length) { nd.innerHTML = "<div class='sbdg-empty'>Không có người nào trong nhóm của bạn có số liệu kỳ này.</div>"; return; }
            var dem = { A: 0, B: 0, C: 0, D: 0, F: 0 }, tongDiem = 0, tongTL = 0;
            r.forEach(function (x) { if (dem[x.XepLoai] != null) dem[x.XepLoai]++; tongDiem += num(x.Diem); tongTL += num(x.DiemTichLuy); });
            nd.innerHTML = "<div class='sbdg-kpis'>" +
                kpiN("Số người", f(r.length), "có số liệu trong kỳ") +
                kpiN("Điểm KPI bình quân", f(tongDiem / r.length, 1), "trung bình nhóm") +
                kpiN("Tổng điểm tích luỹ", f(tongTL, 1), "cùng số Điểm đánh giá & KPI") +
                kpiN("Xếp loại", "<span class='sbdg-xl'>" + ["A", "B", "C", "D", "F"].map(function (g) { return "<span class='sbdg-xl-o'><span class='sbdg-grade " + g + "'>" + g + "</span><span class='num'>" + dem[g] + "</span></span>"; }).join("") + "</span>", "theo điểm KPI") +
                "</div><div class='sbdg-card'><h4><i class='fas fa-users'></i>Bảng điểm nhóm<span class='sp'></span><span class='mut' style='font-size:12px;font-weight:600'>Bấm vào một người để xem bảng kê</span></h4><div class='sbdg-wrap' data-k='bang'></div></div>";
            bang();
        }
        var COT = [["HoTen", "Họ tên", 0], ["SoViec", "Việc HT", 1], ["HChuan", "Giờ chuẩn", 1], ["Hhq", "Giờ QĐ KPI", 1], ["HS", "Hệ số giờ", 1], ["Diem", "Điểm KPI", 1], ["XepLoai", "Xếp loại", 0], ["DiemTichLuy", "Tích luỹ", 1]];
        function bang() {
            var box = nd.querySelector("[data-k='bang']"); if (!box) return;
            var r = st.rows.filter(function (x) { return !st.loc || sbCo(String(x.HoTen || ""), st.loc); });
            r.sort(function (a, b) {
                var va = a[st.sap], vb = b[st.sap], c = (typeof va === "number" || typeof vb === "number") ? num(va) - num(vb) : String(va || "").localeCompare(String(vb || ""), "vi");
                return st.tang ? c : -c;
            });
            box.innerHTML = "<table class='sbdg-tbl'><thead><tr>" + COT.map(function (c) {
                return "<th" + (c[2] ? " class='r'" : "") + " data-sap='" + c[0] + "' role='button' tabindex='0' title='Sắp xếp'>" + c[1] + (st.sap === c[0] ? " <i class='fas fa-sort-" + (st.tang ? "up" : "down") + "'></i>" : "") + "</th>";
            }).join("") + "</tr></thead><tbody>" + (r.length ? r.map(function (x) {
                return "<tr data-tk='" + esc(x.TaiKhoanId) + "'><td class='ten'>" + esc(x.HoTen) + (x.LaToi ? " <span class='mut'>(tôi)</span>" : "") + (num(x.Cap) > 1 ? "<small>cấp dưới " + x.Cap + " bậc</small>" : "") + "</td>" +
                    "<td class='r num' data-l='Việc HT'>" + f(x.SoViec) + "</td><td class='r num' data-l='Giờ chuẩn'>" + f(x.HChuan, 0) + "</td>" +
                    "<td class='r num' data-l='Giờ QĐ KPI'>" + f(x.Hhq, 1) + "</td><td class='r num' data-l='Hệ số giờ'>" + k2(x.HS) + "</td>" +
                    "<td class='r num' data-l='Điểm KPI'><b>" + f(x.Diem, 1) + "</b></td>" +
                    "<td data-l='Xếp loại'><span class='sbdg-grade " + esc(x.XepLoai) + "'>" + esc(x.XepLoai || "—") + "</span></td>" +
                    "<td class='r num' data-l='Tích luỹ'><b>" + f(x.DiemTichLuy, 1) + "</b></td></tr>";
            }).join("") : "<tr><td colspan='8' class='sbdg-empty'>Không tìm thấy.</td></tr>") + "</tbody></table>";
            Array.prototype.forEach.call(box.querySelectorAll("th[data-sap]"), function (th) {
                function doi() { var k = th.getAttribute("data-sap"); if (st.sap === k) st.tang = !st.tang; else { st.sap = k; st.tang = k === "HoTen" || k === "XepLoai"; } bang(); }
                th.addEventListener("click", doi);
                th.addEventListener("keydown", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); doi(); } });
            });
            Array.prototype.forEach.call(box.querySelectorAll("tr[data-tk]"), function (tr) {
                tr.addEventListener("click", function () { if (opt.onChon) opt.onChon(tr.getAttribute("data-tk"), { tu: st.tu, den: st.den }); });
            });
        }
        function kpiN(ten, gt, ghi) { return "<div class='sbdg-kpi'><small>" + ten + "</small><b>" + gt + "</b>" + (ghi ? "<em>" + ghi + "</em>" : "") + "</div>"; }
        var api = { reload: tai };
        host.__sbdgNhom = api;
        tai();
        return api;
    }

    /* =====================================================================
       KHỐI GỘP: tab con "Của tôi" · "Nhóm của tôi" — dùng ở tab QuanLyCongViec và trang chủ
       ===================================================================== */
    function trang(host, opt) {
        if (!host) return;
        if (host.__sbdgTrang) return host.__sbdgTrang;
        opt = opt || {};
        host.classList.add("sbdg");
        host.innerHTML = "<div class='sbdg-tabs' role='tablist'>" +
            "<button type='button' role='tab' class='active' aria-selected='true' data-t='toi'><i class='fas fa-user'></i>Của tôi</button>" +
            "<button type='button' role='tab' aria-selected='false' data-t='nhom' hidden><i class='fas fa-users'></i>Nhóm của tôi</button></div>" +
            "<div data-p='toi'></div><div data-p='nhom' hidden></div>";
        var pToi = host.querySelector("[data-p='toi']"), pNhom = host.querySelector("[data-p='nhom']"), nutNhom = host.querySelector("[data-t='nhom']");
        var cn = caNhan(pToi, { taiKhoanId: opt.taiKhoanId, onNguoiXem: function (ds) { if (ds.length > 1) nutNhom.hidden = false; } });
        function chuyen(t) {
            Array.prototype.forEach.call(host.querySelectorAll(".sbdg-tabs [data-t]"), function (b) { var on = b.getAttribute("data-t") === t; b.classList.toggle("active", on); b.setAttribute("aria-selected", on ? "true" : "false"); });
            pToi.hidden = t !== "toi"; pNhom.hidden = t !== "nhom";
            if (t === "nhom") nhom(pNhom, { onChon: function (tk, ky) { chuyen("toi"); cn.dat(tk, ky); host.scrollIntoView({ block: "nearest" }); } });
        }
        Array.prototype.forEach.call(host.querySelectorAll(".sbdg-tabs [data-t]"), function (b) { b.addEventListener("click", function () { chuyen(b.getAttribute("data-t")); }); });
        var api = { chuyen: chuyen, caNhan: cn };
        host.__sbdgTrang = api;
        return api;
    }

    w.SBDG = { congViec: congViec, caNhan: caNhan, mo: mo, nhom: nhom, trang: trang };
})(window, document);

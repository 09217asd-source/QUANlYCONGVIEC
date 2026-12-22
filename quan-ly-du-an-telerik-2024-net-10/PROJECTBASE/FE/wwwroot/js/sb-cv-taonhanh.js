/* =====================================================================================================
   KHỞI TẠO CÔNG VIỆC NHANH khi giao việc cho người lao động (06/12/2026)
   Tạo ngay một công việc trong danh mục «Công việc» (DM_CONGVIEC, màn /CongViec) mà không rời màn đang giao việc;
   lưu xong trả công việc vừa tạo qua callback để màn gọi chọn luôn vào ô đang giao.
   - Ô tối thiểu: tên (*), mã (trống = tự sinh), cách tính (theo ngày / sản lượng / khoán trọn gói = loại chấm công + cách quy đổi),
     đơn vị tính, định mức / ngày (sản lượng), mức công / ngày (đ) hoặc tiền khoán / gói.
   - Chống trùng: gõ tên → gợi ý công việc cùng tên / gần giống → bấm để chọn công việc có sẵn (không tạo trùng); máy chủ chặn lần nữa khi lưu.
   - Quyền: dùng quyền Thêm của danh mục Công việc (không quyền mới). Không có quyền → vẫn tìm & chọn công việc có sẵn, nút Tạo khoá.
   API: POST /CongViec/TaoNhanhApi/{khoitao|kiemtra|chitiet|tao} (Controllers/DANHMUC/CongViecController.TaoNhanh.cs → API danh mục sẵn có).
   Dùng:
     SBCvTaoNhanh.mo({ ten, khiXong: function (cv, laCoSan) {} })     — mở khung; cv = {Id, TenGoi, Ma, DinhMuc, DonVi, MucCongMin, LoaiChamCongId}
     SBCvTaoNhanh.nut({ khiXong, nhan, ten })                          — trả <button> «＋ Công việc mới» (tự mở khung)
     SBCvTaoNhanh.ganSelect(select, { khiXong, chuOption })            — gắn nút cạnh <select>; xong thì thêm <option>, chọn và phát «change»
   Mọi lần tạo / chọn đều phát sự kiện window «sb:congviec-moi» (detail = cv) để màn khác đang mở tự cập nhật danh sách.
   ===================================================================================================== */
(function () {
    "use strict";
    if (window.SBCvTaoNhanh) return;
    var API = "/CongViec/TaoNhanhApi/", _khoiTao = null, _dangMo = null;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loi) { if (!m) return; if (window.toastr) toastr[loi ? "error" : (loi === 0 ? "warning" : "success")](m); else if (loi && typeof showErrorNotify === "function") showErrorNotify(m); else if (!loi && typeof showSuccessNotify === "function") showSuccessNotify(m); else alert(m); }
    function goi(lenh, d) {
        return fetch(API + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(d || {}), credentials: "same-origin" })
            .then(function (r) { if (r.status === 401 || r.status === 403) throw new Error("Phiên đăng nhập đã hết, vui lòng đăng nhập lại."); return r.json(); },
                  function () { throw new Error("Không kết nối được máy chủ."); })
            .then(function (r) { if (!r) throw new Error("Lỗi máy chủ."); if (!r.IsSuccess) { var e = new Error(r.Message || "Lỗi máy chủ."); e.data = r.Data; throw e; } return r; });
    }
    function docSo(s) { s = String(s == null ? "" : s).trim(); if (!s) return null; s = s.replace(/\s/g, "").replace(/\./g, "").replace(",", "."); var n = Number(s); return isFinite(n) ? n : NaN; }
    function viSo(n) { return n == null || n === "" || !isFinite(n) ? "" : Number(n).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function khoiTao() { if (!_khoiTao) _khoiTao = goi("khoitao").then(function (r) { return r.Data || {}; }, function (e) { _khoiTao = null; throw e; }); return _khoiTao; }

    /* ---------- CSS (biến theme, nút trắng chữ màu, ≥41px; điện thoại: full màn, chân ghim đáy, nút chia đều) ---------- */
    function css() {
        if (document.getElementById("sbCvtnCss")) return;
        var s = document.createElement("style"); s.id = "sbCvtnCss";
        s.textContent =
            ".sb-cvtn-nut{min-height:41px;min-width:max-content;padding:0 12px;border:1px solid var(--border-color,#dfe5ee);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;font-size:13px;cursor:pointer;display:inline-flex;align-items:center;gap:6px;white-space:nowrap;flex:0 0 auto}" +
            ".sb-cvtn-nut:hover{border-color:var(--primary-color,#3166b3)}.sb-cvtn-nut:disabled{opacity:.5;cursor:default}" +
            ".sb-cvtn-hang{display:flex;gap:8px;align-items:stretch;min-width:0}.sb-cvtn-hang>select,.sb-cvtn-hang>.form-control{flex:1 1 auto;min-width:0}" +
            ".sb-cvtn-nen{position:fixed;inset:0;z-index:20050;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".sb-cvtn{background:var(--color-white,#fff);color:var(--text-color,#334155);width:min(560px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;border-radius:var(--sb-bo-khung,10px);box-shadow:0 18px 48px rgba(15,23,42,.28);overflow:hidden}" +
            ".sb-cvtn-dau{display:flex;align-items:center;gap:10px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e5e9f0)}" +
            ".sb-cvtn-dau h4{margin:0;font-size:16px;font-weight:700;flex:1 1 auto;min-width:0;display:flex;align-items:center;gap:8px}.sb-cvtn-dau h4 i{color:var(--primary-color,#3166b3)}" +
            ".sb-cvtn-x{width:41px;height:41px;border:0;background:transparent;font-size:24px;line-height:1;color:var(--text-color,#64748b);cursor:pointer;border-radius:8px;flex:0 0 auto}.sb-cvtn-x:hover{background:var(--primary-color-soft,#eef3fb)}" +
            ".sb-cvtn-than{padding:14px;overflow:auto;display:flex;flex-direction:column;gap:12px}" +
            ".sb-cvtn-than label{display:block;font-size:13px;font-weight:600;margin:0 0 4px}.sb-cvtn-than label .bb{color:var(--color-danger-text,#dc2626)}" +
            ".sb-cvtn-than input[type=text]{width:100%;min-height:41px;padding:0 12px;border:1px solid var(--border-color,#dfe5ee);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:inherit;font-size:14px}" +
            ".sb-cvtn-than input[type=text]:focus{outline:0;border-color:var(--primary-color,#3166b3);box-shadow:0 0 0 3px var(--primary-color-soft,rgba(49,102,179,.15))}" +
            ".sb-cvtn-o2{display:grid;grid-template-columns:1fr 1fr;gap:10px}" +
            ".sb-cvtn-seg{display:grid;grid-template-columns:repeat(3,1fr);gap:4px;padding:3px;border-radius:10px;background:var(--primary-color-soft,#eef3fb)}" +
            ".sb-cvtn-seg button{min-height:41px;min-width:0;padding:0 6px;border:0;border-radius:8px;background:transparent;color:var(--text-color,#4c5768);font-weight:600;font-size:13px;cursor:pointer;line-height:1.2}" +
            ".sb-cvtn-seg button.on{background:var(--color-white,#fff);color:var(--primary-color,#3166b3);box-shadow:0 1px 3px rgba(15,23,42,.15)}" +
            ".sb-cvtn-goiy{display:flex;flex-direction:column;gap:6px}.sb-cvtn-goiy:empty{display:none}" +
            ".sb-cvtn-goiy .t{font-size:12px;color:var(--text-color,#64748b)}.sb-cvtn-goiy .t.canh{color:var(--color-warning-text,#b45309);font-weight:600}" +
            ".sb-cvtn-goiy .ds{display:flex;flex-wrap:wrap;gap:6px}" +
            ".sb-cvtn-goiy button{min-height:36px;max-width:100%;padding:0 10px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-size:13px;cursor:pointer;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
            ".sb-cvtn-goiy button.trung{border-color:var(--warning-color,#d97706);color:var(--color-warning-text,#b45309);font-weight:600}" +
            ".sb-cvtn-phu{font-size:12px;color:var(--text-color,#64748b);margin-top:4px}" +
            ".sb-cvtn-quyen{padding:10px 12px;border-radius:8px;background:#fff7ed;color:#9a3412;font-size:13px}" +
            ".sb-cvtn-chan{display:flex;gap:8px;justify-content:flex-end;padding:12px 14px;border-top:1px solid var(--border-color,#e5e9f0)}" +
            ".sb-cvtn-chan button{min-height:41px;min-width:max-content;padding:0 16px;border:1px solid var(--border-color,#dfe5ee);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-weight:600;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px}" +
            ".sb-cvtn-chan button.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff}.sb-cvtn-chan button:disabled{opacity:.55;cursor:default}" +
            "@media (max-width:767.98px){.sb-cvtn-nen{padding:0;align-items:stretch}.sb-cvtn{width:100%;max-height:none;height:100%;border-radius:0}" +
            ".sb-cvtn-than{flex:1 1 auto;padding:10px}.sb-cvtn-chan{padding:10px}.sb-cvtn-chan button{flex:1 1 0}.sb-cvtn-dau{padding:8px 10px}}";
        document.head.appendChild(s);
    }

    var KIEU = [
        { k: "GIO", t: "Theo ngày", loai: 1, tip: "Tính theo giờ / ngày công: mức công cho 8 giờ" },
        { k: "SANLUONG", t: "Sản lượng", loai: 2, tip: "Tính theo sản lượng: mức công / ngày ÷ định mức / ngày = đơn giá 1 đơn vị" },
        { k: "GOI", t: "Khoán gói", loai: 2, tip: "Khoán trọn gói: thành tiền = tiền khoán × số gói" }
    ];

    /* ---------- khung tạo nhanh ---------- */
    function mo(opt) {
        opt = opt || {}; css();
        if (_dangMo) _dangMo.dong();
        var kieu = opt.cach && /^(GIO|SANLUONG|GOI)$/.test(opt.cach) ? opt.cach : (Number(opt.loai) === 2 ? "SANLUONG" : "GIO");
        var nen = document.createElement("div"); nen.className = "sb-cvtn-nen";
        nen.innerHTML = "<div class='sb-cvtn' role='dialog' aria-modal='true' aria-labelledby='sbCvtnTieuDe'>" +
            "<div class='sb-cvtn-dau'><h4 id='sbCvtnTieuDe'><i class='fas fa-plus-circle' aria-hidden='true'></i>" + esc(opt.tieuDe || "Công việc mới") + "</h4>" +
            "<button type='button' class='sb-cvtn-x' data-g='dong' aria-label='Đóng' title='Đóng (Esc)'>&times;</button></div>" +
            "<div class='sb-cvtn-than'>" +
            "<div data-k='quyen'></div>" +
            "<div><label for='sbCvtnTen'>Tên công việc <span class='bb'>(*)</span></label><input type='text' id='sbCvtnTen' data-k='ten' maxlength='250' autocomplete='off' placeholder='Ví dụ: Dán nhãn hồ sơ, đóng hộp…'>" +
            "<div class='sb-cvtn-goiy' data-k='goiy' aria-live='polite'></div></div>" +
            "<div><label>Cách tính tiền công</label><div class='sb-cvtn-seg' role='radiogroup' data-k='kieu'>" +
            KIEU.map(function (x) { return "<button type='button' role='radio' data-kieu='" + x.k + "' title='" + esc(x.tip) + "'>" + esc(x.t) + "</button>"; }).join("") + "</div>" +
            "<div class='sb-cvtn-phu' data-k='kieuphu'></div></div>" +
            "<div class='sb-cvtn-o2'><div><label for='sbCvtnDvt'>Đơn vị tính</label><input type='text' id='sbCvtnDvt' data-k='dvt' maxlength='100' list='sbCvtnDvtDs' placeholder='hồ sơ, hộp, tập…'></div>" +
            "<div data-k='odm'><label for='sbCvtnDm'>Định mức / ngày</label><input type='text' id='sbCvtnDm' data-k='dm' inputmode='numeric' placeholder='SL trong 1 ngày công'></div></div>" +
            "<div class='sb-cvtn-o2'><div><label for='sbCvtnMuc' data-k='nhanmuc'>Mức công / ngày (đ)</label><input type='text' id='sbCvtnMuc' data-k='muc' inputmode='decimal' placeholder='Ví dụ: 250.000'><div class='sb-cvtn-phu' data-k='mucphu'></div></div>" +
            "<div><label for='sbCvtnMa'>Mã</label><input type='text' id='sbCvtnMa' data-k='ma' maxlength='50' autocomplete='off' placeholder='Trống = tự sinh'></div></div>" +
            "<datalist id='sbCvtnDvtDs'><option value='giờ'><option value='ngày'><option value='hồ sơ'><option value='hộp'><option value='tập'><option value='trang'><option value='tờ'><option value='mét'><option value='cái'><option value='Gói (trọn gói)'></datalist>" +
            "</div>" +
            "<div class='sb-cvtn-chan'><button type='button' data-g='dong'>Đóng</button><button type='button' class='chinh' data-g='luu'><i class='fas fa-check' aria-hidden='true'></i>Tạo &amp; chọn</button></div></div>";
        // trong hộp Bootstrap đang mở (giữ tiêu điểm trong .modal) → đặt khung vào chính .modal để gõ được
        var ms = document.querySelectorAll(".modal.show"), cha = ms.length ? ms[ms.length - 1] : document.body;
        cha.appendChild(nen);
        // nổi trên mọi cửa sổ đang mở (Kendo popup «full» dùng z-index 100000, hộp phân bổ / người lao động 10050…)
        var zMax = 20050;
        Array.prototype.forEach.call(document.querySelectorAll(".k-window,.k-overlay,.modal.show,.pb-nen,.pcld-nen,[role=dialog]"), function (w) {
            if (w === nen || nen.contains(w) || !w.offsetParent && getComputedStyle(w).position !== "fixed") return;
            var z = parseInt(getComputedStyle(w).zIndex, 10); if (z >= zMax) zMax = z + 10;
        });
        nen.style.zIndex = zMax;
        var hop = nen.firstChild;
        function $(k) { return hop.querySelector("[data-k='" + k + "']"); }
        var nutLuu = hop.querySelector("[data-g='luu']"), dangLuu = false, coQuyen = true, hen = 0, lanTim = 0;

        function veKieu() {
            hop.querySelectorAll("[data-kieu]").forEach(function (b) { var on = b.getAttribute("data-kieu") === kieu; b.classList.toggle("on", on); b.setAttribute("aria-checked", on); });
            var x = KIEU.filter(function (k) { return k.k === kieu; })[0];
            $("kieuphu").textContent = x.tip;
            $("odm").style.visibility = kieu === "SANLUONG" ? "" : "hidden";
            $("nhanmuc").textContent = kieu === "GOI" ? "Tiền khoán / gói (đ)" : "Mức công / ngày (đ)";
            if (kieu === "GOI" && !$("dvt").value.trim()) $("dvt").value = "Gói (trọn gói)";
            if (kieu !== "GOI" && $("dvt").value.trim() === "Gói (trọn gói)") $("dvt").value = "";
            veMucPhu();
        }
        function veMucPhu() {
            var m = docSo($("muc").value), d = docSo($("dm").value), t = "";
            if (m && isFinite(m)) {
                if (kieu === "GIO") t = "≈ " + viSo(Math.round(m / 8)) + " đ / giờ";
                else if (kieu === "SANLUONG" && d && isFinite(d) && d > 0) t = "≈ " + viSo(Math.round(m / d)) + " đ / " + ($("dvt").value.trim() || "đơn vị");
            }
            $("mucphu").textContent = t;
        }

        function chonCoSan(cv) {
            if (!cv || !cv.Id) return;
            nutLuu.disabled = true;
            goi("chitiet", { Id: cv.Id }).then(function (r) { xong(r.Data || cv, true); }, function () { xong(cv, true); });
        }
        function veGoiY(d) {
            var trung = (d && d.Trung) || [], gan = (d && d.GanGiong) || [], h = [];
            if (trung.length) h.push("<div class='t canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Đã có công việc cùng tên — bấm để chọn, không tạo trùng:</div><div class='ds'>" +
                trung.map(function (x) { return "<button type='button' class='trung' data-chon='" + esc(x.Id) + "' title='Chọn công việc có sẵn'>✓ " + esc(x.TenGoi) + "</button>"; }).join("") + "</div>");
            if (gan.length) h.push("<div class='t'>Công việc gần giống (bấm để chọn):</div><div class='ds'>" +
                gan.map(function (x) { return "<button type='button' data-chon='" + esc(x.Id) + "' title='" + esc(x.TenGoi) + "'>" + esc(x.TenGoi) + "</button>"; }).join("") + "</div>");
            $("goiy").innerHTML = h.join("");
            $("goiy")._ds = trung.concat(gan);
            nutLuu.disabled = !coQuyen || dangLuu || trung.length > 0;
        }
        function timTrung() {
            var ten = $("ten").value.trim(), lan = ++lanTim;
            if (ten.length < 2) { veGoiY(null); return; }
            goi("kiemtra", { TenGoi: ten }).then(function (r) { if (lan === lanTim) veGoiY(r.Data); }, function () { });
        }

        function xong(cv, laCoSan) {
            dong();
            try { window.dispatchEvent(new CustomEvent("sb:congviec-moi", { detail: cv })); } catch (e) { }
            bao(laCoSan ? "Đã chọn công việc «" + cv.TenGoi + "»." : "Đã tạo công việc «" + cv.TenGoi + "»" + (cv.Ma ? " (" + cv.Ma + ")" : "") + " trong danh mục.");
            if (typeof opt.khiXong === "function") { try { opt.khiXong(cv, !!laCoSan); } catch (e) { if (window.console) console.error(e); } }
        }
        function luu() {
            if (dangLuu || nutLuu.disabled) return;
            var ten = $("ten").value.trim().replace(/\s+/g, " ");
            if (ten.length < 2) { bao("Nhập tên công việc (ít nhất 2 ký tự).", true); $("ten").focus(); return; }
            var muc = docSo($("muc").value), dm = kieu === "SANLUONG" ? docSo($("dm").value) : (kieu === "GOI" ? 1 : null);
            if (muc != null && (isNaN(muc) || muc < 0)) { bao("Mức công không hợp lệ.", true); $("muc").focus(); return; }
            if (dm != null && (isNaN(dm) || dm < 0)) { bao("Định mức / ngày không hợp lệ.", true); $("dm").focus(); return; }
            var p = {
                TenGoi: ten, Ma: $("ma").value.trim(), DinhMuc: $("dvt").value.trim() || null, DonVi: dm != null ? Math.round(dm) : null, MucCongMin: muc,
                LoaiChamCongId: kieu === "GIO" ? 1 : 2, Cach: kieu === "GOI" ? "GOI" : null, DuAnId: opt.duAnId || null
            };
            dangLuu = true; nutLuu.disabled = true; nutLuu.innerHTML = "<i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang tạo…";
            goi("tao", p).then(function (r) {
                if (r.Message) bao(r.Message, 0);
                xong(r.Data, false);
            }, function (e) {
                dangLuu = false; nutLuu.innerHTML = "<i class='fas fa-check' aria-hidden='true'></i>Tạo &amp; chọn"; nutLuu.disabled = !coQuyen;
                if (e.data && e.data.Trung) veGoiY({ Trung: e.data.Trung, GanGiong: [] });
                bao(e.message, true);
            });
        }

        function phim(e) {
            if (e.key === "Escape") { e.stopPropagation(); e.preventDefault(); dong(); }
            else if (e.key === "Enter" && e.target && e.target.tagName === "INPUT") { e.preventDefault(); luu(); }
        }
        function dong() {
            window.removeEventListener("keydown", phim, true);
            if (nen.parentNode) nen.parentNode.removeChild(nen);
            if (_dangMo === api) _dangMo = null;
            if (opt.nutGoc && opt.nutGoc.focus) try { opt.nutGoc.focus(); } catch (e) { }
        }
        var api = { dong: dong };
        _dangMo = api;
        window.addEventListener("keydown", phim, true);   // window (bắt trước document) → Esc chỉ đóng khung này, không đóng cửa sổ phía dưới
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        hop.addEventListener("click", function (e) {
            var t = e.target.closest ? e.target.closest("button") : null; if (!t) return;
            if (t.getAttribute("data-g") === "dong") return dong();
            if (t.getAttribute("data-g") === "luu") return luu();
            if (t.hasAttribute("data-kieu")) { kieu = t.getAttribute("data-kieu"); veKieu(); return; }
            if (t.hasAttribute("data-chon")) { var id = t.getAttribute("data-chon"), x = ($("goiy")._ds || []).filter(function (c) { return c.Id === id; })[0]; chonCoSan(x || { Id: id, TenGoi: t.textContent }); }
        });
        $("ten").addEventListener("input", function () { clearTimeout(hen); hen = setTimeout(timTrung, 350); });
        ["muc", "dm", "dvt"].forEach(function (k) { $(k).addEventListener("input", veMucPhu); });
        ["muc", "dm"].forEach(function (k) { $(k).addEventListener("blur", function () { var n = docSo(this.value); if (n != null && isFinite(n)) this.value = viSo(n); }); });

        if (opt.ten) $("ten").value = String(opt.ten).trim();
        if (opt.dvt) $("dvt").value = opt.dvt;
        if (opt.muc != null) $("muc").value = viSo(opt.muc);
        veKieu();
        if (opt.ten) timTrung();
        setTimeout(function () { $("ten").focus(); }, 30);

        khoiTao().then(function (d) {
            coQuyen = !!d.CoQuyen;
            if (!coQuyen) {
                $("quyen").innerHTML = "<div class='sb-cvtn-quyen'><i class='fas fa-lock' aria-hidden='true'></i> Tài khoản chưa có quyền <b>Thêm</b> ở danh mục Công việc — vẫn có thể gõ tên để tìm và chọn công việc có sẵn; muốn tạo mới nhờ quản trị cấp quyền.</div>";
                nutLuu.disabled = true; nutLuu.title = "Chưa có quyền Thêm ở danh mục Công việc";
            }
        }, function () { });
        return api;
    }

    /* ---------- nút dùng chung ---------- */
    function nut(opt) {
        opt = opt || {}; css();
        var b = document.createElement("button");
        b.type = "button"; b.className = "sb-cvtn-nut" + (opt.lop ? " " + opt.lop : "");
        b.title = opt.title || "Tạo nhanh công việc mới trong danh mục Công việc rồi chọn luôn";
        b.innerHTML = "<i class='fas fa-plus' aria-hidden='true'></i><span>" + esc(opt.nhan || "Công việc mới") + "</span>";
        if (opt.chiIcon) { b.innerHTML = "<i class='fas fa-plus' aria-hidden='true'></i>"; b.setAttribute("aria-label", opt.nhan || "Công việc mới"); b.style.width = "41px"; b.style.padding = "0"; b.style.justifyContent = "center"; }
        b.addEventListener("click", function (e) {
            e.preventDefault(); e.stopPropagation();
            var o = {}; for (var k in opt) o[k] = opt[k];
            if (typeof opt.ten === "function") o.ten = opt.ten();
            if (typeof opt.duAnId === "function") o.duAnId = opt.duAnId();
            o.nutGoc = b; mo(o);
        });
        return b;
    }

    /* ---------- gắn cạnh <select> sẵn có ---------- */
    function ganSelect(sel, opt) {
        if (typeof sel === "string") sel = document.querySelector(sel);
        if (!sel || sel.__sbCvtn) return null;
        opt = opt || {}; sel.__sbCvtn = 1;
        var wrap = document.createElement("div"); wrap.className = "sb-cvtn-hang";
        sel.parentNode.insertBefore(wrap, sel); wrap.appendChild(sel);
        var o = {}; for (var k in opt) o[k] = opt[k];
        o.khiXong = function (cv, laCoSan) {
            var v = String(cv.Id), co = Array.prototype.some.call(sel.options, function (x) { return String(x.value).toLowerCase() === v.toLowerCase(); });
            if (!co) {
                var op = document.createElement("option"); op.value = v;
                op.textContent = typeof opt.chuOption === "function" ? opt.chuOption(cv) : cv.TenGoi + (cv.Ma ? " (" + cv.Ma + ")" : "");
                sel.appendChild(op);
            }
            Array.prototype.forEach.call(sel.options, function (x) { if (String(x.value).toLowerCase() === v.toLowerCase()) sel.value = x.value; });
            sel.disabled = false;
            sel.dispatchEvent(new Event("change", { bubbles: true }));   // jQuery .on("change") cũng nhận sự kiện gốc
            if (typeof opt.khiXong === "function") opt.khiXong(cv, laCoSan);
        };
        var b = nut(o); wrap.appendChild(b);
        return b;
    }

    window.SBCvTaoNhanh = { mo: mo, nut: nut, ganSelect: ganSelect };
})();

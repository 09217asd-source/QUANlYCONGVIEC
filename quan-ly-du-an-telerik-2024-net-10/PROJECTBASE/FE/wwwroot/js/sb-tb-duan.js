/* ===== SmartBee – Thông báo dự án của tôi (12/12/2026) =====
   Chủ dự án: «Những ai có thẩm quyền với các dự án (Chủ trì, quản lý, Đối tác, chấm công): có người điểm danh, chấm công, xin đăng ký tham gia dự án,
   có báo sản lượng, duyệt sản lượng… là gửi thông báo đến người đó».
   Hộp nhỏ để MỖI NGƯỜI tự chọn cách nhận thông báo các dự án mình có thẩm quyền (chủ trì / quản lý chấm công / uỷ quyền / phụ trách chính / đối tác):
     Mặc định theo vai trò · Đầy đủ (việc cần xử lý báo ngay + tin tóm tắt) · Chỉ tóm tắt · Chỉ việc cần xử lý · Tắt — chung cho mọi dự án, hoặc riêng từng dự án.
   Chọn là lưu luôn (không nút Lưu). Lối vào: chuông › menu «tắt tạm» › «Thông báo dự án của tôi…», ?tbduan=1, SBTbDuAn.mo().
   Nguồn: POST /ChamCongNhanVien/TbThamQuyenApi/{tc-doc|tc-luu} → BE chamcongnhanvien/tbtq-* → sp_DUAN_TB_ThamQuyen
   (DOCUMENTS/ChamCong/ChamNhanh/thongbao_thamquyen_duan_12-12.sql). Khung hộp dùng chung .sbcn-* (✕, Esc, bấm nền đều đóng; điện thoại full màn). */
(function (w, d) {
    "use strict";
    if (w.SBTbDuAn) return;
    var CD = [["", "Mặc định", "Theo vai trò: người quản lý nhận đầy đủ, đối tác chỉ nhận tóm tắt"],
              ["DAYDU", "Đầy đủ", "Việc cần xử lý (đăng ký, tự khai chờ duyệt, việc phát sinh, lượt chấm gắn cờ) báo ngay + mỗi ngày một tin tóm tắt"],
              ["TOMTAT", "Chỉ tóm tắt", "Mỗi dự án mỗi ngày một tin tóm tắt (có số việc đang chờ duyệt), không báo từng việc"],
              ["XULY", "Chỉ việc cần xử lý", "Chỉ báo việc cần bạn kiểm tra / duyệt, không nhận tin tóm tắt"],
              ["TAT", "Tắt", "Không nhận thông báo của dự án"]];
    var TEN = {}; CD.forEach(function (x) { TEN[x[0]] = x[1]; });
    var hop = null, nen = null, truocDo = null, D = null, tim = "";

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function goi(id, o) {
        return fetch("/ChamCongNhanVien/TbThamQuyenApi/" + id, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json; charset=utf-8", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(o || {}) })
            .then(function (r) { var ct = r.headers.get("content-type") || ""; if (!r.ok || ct.indexOf("json") < 0) throw new Error("Hết phiên hoặc lỗi máy chủ."); return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return typeof r.Data === "string" ? JSON.parse(r.Data) : r.Data; });
    }
    function bao(loai, m) { if (w.toastr && toastr[loai]) toastr[loai](m); else if (loai === "error") alert(m); }
    function css() {
        if (d.getElementById("sbTbdaCss")) return;
        var s = d.createElement("style"); s.id = "sbTbdaCss";
        s.textContent =
            ".sbtbda-hop{width:min(720px,96vw)}.sbtbda-ghi{margin:0 0 12px;font-size:13px;line-height:1.5;color:var(--font-color,#6b7686)}" +
            ".sbtbda-khoi{border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:12px;margin:0 0 12px;background:var(--color-white,#fff)}" +
            ".sbtbda-khoi h3{margin:0 0 8px;font-size:14px;font-weight:700;color:var(--text-title-color,#35445c)}" +
            ".sbtbda-cd{display:flex;flex-wrap:wrap;gap:8px}.sbtbda-cd button{min-height:41px;min-width:max-content;padding:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-size:13px;font-weight:600;cursor:pointer}" +
            ".sbtbda-cd button[aria-pressed='true']{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);box-shadow:inset 0 0 0 1px var(--primary-color,#3166b3)}" +
            ".sbtbda-mota{margin:8px 0 0;font-size:12.5px;color:var(--font-color,#6b7686)}" +
            ".sbtbda-tim{width:100%;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 12px;font-size:13px;margin:0 0 8px}" +
            ".sbtbda-ds{display:flex;flex-direction:column;gap:6px}.sbtbda-da{display:grid;grid-template-columns:1fr 220px;gap:8px 12px;align-items:center;padding:8px 0;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".sbtbda-da:last-child{border-bottom:0}.sbtbda-ten{min-width:0}.sbtbda-ten b{display:block;font-size:13.5px;color:var(--text-title-color,#35445c)}.sbtbda-ten small{display:block;font-size:12px;color:var(--font-color,#6b7686);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
            ".sbtbda-vt{display:flex;flex-wrap:wrap;gap:4px;margin-top:4px}.sbtbda-vt span{font-size:12px;line-height:20px;padding:0 8px;border-radius:10px;border:1px solid var(--border-color,#e2e7ee);color:var(--text-color,#4c5768)}" +
            ".sbtbda-da select{height:41px;width:100%;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 8px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#4c5768)}" +
            ".sbtbda-hl{font-size:12px;color:var(--font-color,#6b7686);grid-column:2}.sbtbda-trong{padding:24px 8px;text-align:center;color:var(--font-color,#6b7686);font-size:13px}" +
            "@media (max-width:767.98px){.sbtbda-da{grid-template-columns:1fr}.sbtbda-hl{grid-column:1}.sbtbda-cd button{flex:1 1 calc(50% - 8px)}}";
        d.head.appendChild(s);
    }
    function moHop() {
        dongHop(); css(); truocDo = d.activeElement;
        nen = d.createElement("div"); nen.className = "sbcn-nen";
        hop = d.createElement("div"); hop.className = "sbcn-hop sbtbda-hop"; hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true"); hop.setAttribute("aria-labelledby", "sbtbdaTieuDe");
        hop.innerHTML = "<div class='sbcn-dau'><span class='sbcn-dau__ic'><i class='fas fa-bell' aria-hidden='true'></i></span><h2 id='sbtbdaTieuDe'>Thông báo dự án của tôi</h2>" +
            "<button type='button' class='sbcn-x' data-dong aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbcn-than'></div><div class='sbcn-chan'><button type='button' class='btn btn-light border sbcn-nut' data-dong>Đóng</button></div>";
        d.body.appendChild(nen); d.body.appendChild(hop); d.documentElement.classList.add("sbcn-mo");
        nen.addEventListener("click", dongHop);
        hop.addEventListener("click", bam); hop.addEventListener("change", doi); hop.addEventListener("input", function (e) { if (e.target.matches(".sbtbda-tim")) { tim = e.target.value; veDs(); } });
    }
    function dongHop() {
        if (!hop) return; hop.remove(); if (nen) nen.remove(); hop = nen = null; d.documentElement.classList.remove("sbcn-mo");
        if (truocDo && truocDo.focus) try { truocDo.focus({ preventScroll: true }); } catch (e) { }
    }
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && hop) { e.stopPropagation(); dongHop(); } }, true);
    function than() { return hop.querySelector(".sbcn-than"); }

    function vaiTro(x) {
        var v = [];
        if (x.LaChuTri) v.push("Chủ trì"); if (x.LaChinh) v.push("Phụ trách chính ★"); if (x.LaQuanLy) v.push(x.LaUyQuyen ? "Quản lý chấm công (uỷ quyền)" : "Quản lý chấm công"); if (x.LaDoiTac) v.push("Đối tác");
        return v.map(function (t) { return "<span>" + esc(t) + "</span>"; }).join("");
    }
    function ve() {
        var chung = D.CheDoChung || "", m = CD.filter(function (x) { return x[0] === chung; })[0];
        than().innerHTML =
            "<p class='sbtbda-ghi'>Bạn có thẩm quyền ở các dự án dưới đây. Khi có người điểm danh, chấm công, xin đăng ký tham gia, báo sản lượng, được duyệt / trả lại… hệ thống báo qua chuông. " +
            "Việc của chính bạn không báo lại cho bạn. Tin tóm tắt mỗi dự án một tin mỗi ngày, tự cập nhật số, không bật lên.</p>" +
            "<section class='sbtbda-khoi'><h3>Cách nhận chung cho mọi dự án</h3><div class='sbtbda-cd' role='group' aria-label='Cách nhận chung'>" +
            CD.map(function (x) { return "<button type='button' data-chung='" + x[0] + "' aria-pressed='" + (x[0] === chung) + "' title='" + esc(x[2]) + "'>" + esc(x[1]) + "</button>"; }).join("") +
            "</div><p class='sbtbda-mota'>" + esc(m ? m[2] : "") + "</p></section>" +
            "<section class='sbtbda-khoi'><h3>Riêng từng dự án (" + (D.DuAn || []).length + ")</h3>" +
            ((D.DuAn || []).length > 8 ? "<input type='search' class='sbtbda-tim' placeholder='Tìm mã / tên dự án…' aria-label='Tìm dự án' value='" + esc(tim) + "'>" : "") +
            "<div class='sbtbda-ds'></div></section>";
        veDs();
    }
    function veDs() {
        var q = chuan(tim), l = (D.DuAn || []).filter(function (x) { return !q || chuan(x.MaDuAn + " " + x.TenDuAn).indexOf(q) >= 0; }), el = hop.querySelector(".sbtbda-ds");
        if (!(D.DuAn || []).length) { el.innerHTML = "<div class='sbtbda-trong'>Bạn chưa có thẩm quyền ở dự án nào đang chạy.</div>"; return; }
        if (!l.length) { el.innerHTML = "<div class='sbtbda-trong'>Không có dữ liệu</div>"; return; }
        el.innerHTML = l.map(function (x) {
            return "<div class='sbtbda-da'><div class='sbtbda-ten'><b>" + esc(x.MaDuAn) + "</b><small title='" + esc(x.TenDuAn) + "'>" + esc(x.TenDuAn) + "</small><div class='sbtbda-vt'>" + vaiTro(x) + "</div></div>" +
                "<select data-da='" + esc(x.DuAnId) + "' aria-label='Cách nhận dự án " + esc(x.MaDuAn) + "'><option value=''" + (x.CheDo ? "" : " selected") + ">Theo cách chung</option>" +
                CD.slice(1).map(function (c) { return "<option value='" + c[0] + "'" + (x.CheDo === c[0] ? " selected" : "") + ">" + esc(c[1]) + "</option>"; }).join("") + "</select>" +
                "<span class='sbtbda-hl'>Đang áp dụng: " + esc(TEN[x.HieuLuc] || x.HieuLuc) + "</span></div>";
        }).join("");
    }
    function luu(duAnId, cheDo) {
        return goi("tc-luu", { DuAnId: duAnId || null, CheDo: cheDo || null }).then(function (r) { D = r || D; ve(); bao("success", "Đã lưu cách nhận thông báo."); }, function (e) { bao("error", e.message); ve(); });
    }
    function bam(e) {
        if (e.target.closest("[data-dong]")) { e.preventDefault(); dongHop(); return; }
        var b = e.target.closest("[data-chung]"); if (b) luu(null, b.getAttribute("data-chung"));
    }
    function doi(e) { var s = e.target.closest("select[data-da]"); if (s) luu(s.getAttribute("data-da"), s.value); }

    function mo() {
        moHop(); than().innerHTML = "<div class='sbtbda-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>";
        goi("tc-doc").then(function (r) { if (!hop) return; D = r || { DuAn: [] }; ve(); }, function (e) { if (hop) than().innerHTML = "<div class='sbtbda-trong'>" + esc(e.message) + "</div>"; });
    }
    w.SBTbDuAn = { mo: mo, dong: dongHop };
})(window, document);

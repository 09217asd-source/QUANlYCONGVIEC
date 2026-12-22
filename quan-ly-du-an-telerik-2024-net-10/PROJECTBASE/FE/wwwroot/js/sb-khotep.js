/* 16/12/2026 — «TỐI ƯU KHO TỆP» (lưu tệp thông minh: chống trùng SHA-256 · nén Zstd · ảnh WebP)
   Thiết kế: DOCUMENTS/HeThong/KhoTep/ThietKe_KhoTep_ThongMinh_16-12.md · BE: BE/Helper/KhoTep/KhoTepToiUu.cs (+ KhoTepThongMinh / KhoTepPhucVu)
   Gắn vào màn «Kho lưu trữ & Hiệu năng máy chủ» (sb-kholuutru.js tự nạp tệp này) — /CauHinhHeThong/KhoLuuTru + tab trong /CauHinhHeThong.
   API: GET /CauHinhHeThong/KhoLuuTruApi/tep-trang-thai · POST /CauHinhHeThong/KhoLuuTruGhi/tep-{kiem-thu|bat-dau|tam-dung|tiep-tuc|dung|doi-chieu|cai-dat}
   Quyền (chức năng cauhinhhethong_kholuutrucontroller): Xem = xem; Cập nhật = kiểm thử / tạm dừng / tiếp tục / dừng / đối chiếu / cài đặt; Xoá = bắt đầu tối ưu (gõ TOIUU).
   URL tệp cũ giữ nguyên: tệp đã tối ưu đọc qua tệp đánh dấu «tên.sbz» cạnh chỗ cũ, giải nén theo luồng khi xem / tải.
   SBKhoTep.mount($el) */
(function (w, $) {
    "use strict";
    if (w.SBKhoTep) return;
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var API = "/CauHinhHeThong/KhoLuuTruApi/", GHI = "/CauHinhHeThong/KhoLuuTruGhi/";
    function DL(b) {
        if (b == null || isNaN(b)) return "—";
        var d = ["B", "KB", "MB", "GB", "TB"], i = 0, v = Number(b), am = v < 0; v = Math.abs(v);
        while (v >= 1024 && i < d.length - 1) { v /= 1024; i++; }
        return (am ? "−" : "") + (i === 0 ? v : v.toFixed(v >= 100 ? 0 : 1)).toString().replace(".", ",") + " " + d[i];
    }
    function SO(n) { return n == null ? "—" : Number(n).toLocaleString("vi-VN"); }
    function PT(a, b) { return b > 0 ? (a * 100 / b) : 0; }
    function GIO(v) { var d = v ? new Date(v) : null; return d && !isNaN(d) ? d.toLocaleTimeString("vi-VN") + " " + d.toLocaleDateString("vi-VN") : ""; }
    var TINH = { NGHI: ["Chưa chạy", "xam"], DANGCHAY: ["Đang chạy", "xanh"], TAMDUNG: ["Tạm dừng", "vang"], CHODEM: ["Chờ khung giờ đêm", "vang"], XONG: ["Xong", "xanh"], LOI: ["Lỗi", "do"], DADUNG: ["Đã dừng", "xam"] };
    var VIEC = { KIEMTHU: "Kiểm thử (không đổi tệp)", TOIUU: "Tối ưu kho tệp", DOICHIEU: "Đối chiếu số tham chiếu" };
    var ANH = {
        KHONGMAT: "Không mất dữ liệu — PNG → WebP không mất điểm ảnh, chỉ khi nhỏ hơn; JPG giữ nguyên",
        NEN: "Nén mạnh (mặc định) — WebP chất lượng 78, thu nhỏ còn rộng 1920 px; MẤT thông tin EXIF / GPS của ảnh",
        TAT: "Không đổi ảnh — ảnh chỉ được chống trùng"
    };

    function get(lenh) {
        var d = $.Deferred();
        $.ajax({ url: API + lenh, type: "GET", dataType: "json", global: false, cache: false, timeout: 60000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không lấy được số liệu."); })
            .fail(function (x) { d.reject(x && x.status === 403 ? (x.responseText || "Không có quyền.") : x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : (x && x.responseText && x.responseText.length < 400 ? x.responseText : "Không kết nối được máy chủ.")); });
        return d.promise();
    }
    function post(lenh, du) {
        var d = $.Deferred();
        $.ajax({ url: GHI + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(du || {}), dataType: "json", global: false, timeout: 60000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không thực hiện được."); })
            .fail(function (x) { d.reject(x && x.responseText && x.responseText.length < 400 ? x.responseText : "Không kết nối được máy chủ."); });
        return d.promise();
    }

    function css() {
        if (document.getElementById("sbKhoTepCss")) return;
        var s = document.createElement("style"); s.id = "sbKhoTepCss";
        s.textContent =
            ".kt-so4{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px}" +
            ".kt-o{border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-o,8px);padding:10px 12px;display:flex;flex-direction:column;gap:2px;min-width:0}" +
            ".kt-o span{font-size:12px;color:var(--text-muted,#6b7686)}.kt-o b{font-size:18px;color:var(--text-title-color,#35445c);overflow-wrap:anywhere}.kt-o.tot b{color:var(--success,#198754)}" +
            ".kt-dong{display:flex;align-items:center;gap:8px;flex-wrap:wrap;font-size:13px}" +
            ".kt-dong .klt-thanh{flex:1 1 200px}.kt-dong .klt-thanh>i{background:var(--primary-color,#3166b3)}" +
            ".klt-nhan.do{color:var(--danger,#dc3545)}" +
            ".kt-cd{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:8px 14px}" +
            ".kt-cd label{display:flex;flex-direction:column;gap:4px;margin:0;font-size:12.5px;color:var(--text-muted,#6b7686)}" +
            ".kt-cd label.kt-chk{flex-direction:row;align-items:center;gap:8px;color:var(--text-color,#35445c);font-size:13px;min-height:var(--sb-nut,41px);cursor:pointer}" +
            ".kt-cd select,.kt-cd input[type=number]{min-height:var(--sb-nut,41px);border:1px solid var(--border-color,#d6dbe3);border-radius:var(--sb-bo-o,8px);padding:0 10px;background:var(--bg-card,#fff);color:var(--text-color,#35445c);font-size:13.5px}" +
            ".kt-cd .kt-rong2{grid-column:1/-1}" +
            ".kt-loi{max-height:160px;overflow:auto;font-size:12px;margin:0;padding-left:18px;color:var(--danger,#dc3545)}" +
            ".kt-ct{display:flex;flex-direction:column;gap:8px}" +
            "@media (max-width:767.98px){.kt-cd{grid-template-columns:minmax(0,1fr)}.kt-so4{grid-template-columns:1fr 1fr}}";
        document.head.appendChild(s);
    }

    /** Hộp xác nhận gõ chữ — có ✕, Esc, bấm nền để đóng (giống «Cất kho»). */
    function xacNhan(tieuDe, html, chu, nhan) {
        var d = $.Deferred();
        var $n = $("<div class='klt-nen' role='dialog' aria-modal='true'><div class='klt-hop'><div class='klt-hop-dau'><b></b><button type='button' class='kt-dong' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='klt-hop-than'></div><div class='klt-hop-chan'><button type='button' class='btn klt-b kt-huy'>Huỷ</button><button type='button' class='btn klt-b nguy kt-ok' disabled></button></div></div></div>").appendTo("body");
        $n.find(".klt-hop-dau b").text(tieuDe);
        $n.find(".klt-hop-than").html(html + "<label style='margin:0'>Gõ <b>" + E(chu) + "</b> để xác nhận</label><input type='text' autocomplete='off' spellcheck='false'/>");
        $n.find(".kt-ok").text(nhan);
        $n.find(".klt-hop-dau button").css({ width: "var(--sb-nut,41px)", height: "var(--sb-nut,41px)", border: 0, background: "none" });
        function dong(ok) { $(document).off("keydown.ktHop"); $n.remove(); if (ok) d.resolve(); else d.reject(); }
        $n.on("click", function (e) { if (e.target === $n[0]) dong(false); });
        $n.on("click", ".kt-dong,.kt-huy", function () { dong(false); });
        $n.on("input", "input", function () { $n.find(".kt-ok").prop("disabled", this.value.trim() !== chu); });
        $n.on("click", ".kt-ok", function () { dong(true); });
        $(document).on("keydown.ktHop", function (e) { if (e.key === "Escape") dong(false); else if (e.key === "Enter" && !$n.find(".kt-ok").prop("disabled")) dong(true); });
        setTimeout(function () { $n.find("input").trigger("focus"); }, 30);
        return d.promise();
    }

    function bangLoai(tl) {
        var ks = Object.keys(tl || {});
        if (!ks.length) return "<div class='klt-rong'>Chưa có số liệu theo loại tệp.</div>";
        ks.sort(function (a, b) { return (tl[b][1] - tl[b][2]) - (tl[a][1] - tl[a][2]); });
        var t = [0, 0, 0];
        var r = ks.map(function (k) {
            var v = tl[k]; t[0] += v[0]; t[1] += v[1]; t[2] += v[2];
            return "<tr><td>" + E(k) + "</td><td class='s'>" + SO(v[0]) + "</td><td class='s'>" + DL(v[1]) + "</td><td class='s'>" + DL(v[2]) + "</td><td class='s'>" + DL(v[1] - v[2]) + "</td><td class='s'>" + PT(v[1] - v[2], v[1]).toFixed(0) + " %</td></tr>";
        }).join("");
        return "<div class='klt-cuon'><table class='klt-bang'><thead><tr><th>Loại tệp → cách lưu</th><th class='s'>Số tệp</th><th class='s'>Trước</th><th class='s'>Sau</th><th class='s'>Giảm</th><th class='s'>%</th></tr></thead><tbody>" + r +
            "<tr><td><b>Cộng</b></td><td class='s'><b>" + SO(t[0]) + "</b></td><td class='s'><b>" + DL(t[1]) + "</b></td><td class='s'><b>" + DL(t[2]) + "</b></td><td class='s'><b>" + DL(t[1] - t[2]) + "</b></td><td class='s'><b>" + PT(t[1] - t[2], t[1]).toFixed(0) + " %</b></td></tr></tbody></table></div>";
    }

    function mount($el) {
        css();
        var Q = { Xem: true }, hen = null, du = null, $k = $el;
        $k.html("<div class='klt-the'><h3><i class='fas fa-compress-arrows-alt'></i>Tối ưu kho tệp — chống trùng · nén · ảnh WebP<span class='klt-phai'><button type='button' class='btn klt-b nho kt-nap'><i class='fas fa-sync-alt'></i>Xem lại</button></span></h3>" +
            "<p class='klt-ghi'>Chuyển tệp đính kèm cũ sang cách lưu mới để giảm dung lượng máy chủ: tệp <b>trùng nội dung</b> (SHA-256) chỉ giữ một bản; PDF / Word cũ / Excel cũ / CSV / văn bản nén <b>Zstd</b> (chỉ giữ khi giảm ≥ 10 %); ảnh theo chế độ chọn dưới đây; DOCX / XLSX / ZIP / RAR / video đã nén sẵn thì giữ nguyên. " +
            "Mỗi tệp: nén ra tệp tạm → giải nén lại so SHA-256 → ghi CSDL → <b>mới xoá bản gốc</b>. Đường dẫn cũ vẫn mở được (tệp đánh dấu «.sbz» cạnh chỗ cũ). Nên chạy <b>«Kiểm thử»</b> trước — không đổi tệp nào, chỉ đếm sẽ giảm bao nhiêu.</p>" +
            "<div class='kt-ct'><div class='klt-rong'><i class='fas fa-spinner fa-spin'></i> Đang đọc…</div></div></div>");

        function ve(d) {
            du = d;
            var t = d.TrangThai || {}, cd = d.CaiDat || {}, kt = d.KiemThuCuoi;
            var tinh = TINH[t.Tinh] || [t.Tinh || "", "xam"], chay = t.Tinh === "DANGCHAY" || t.Tinh === "CHODEM", dung = t.Tinh === "TAMDUNG";
            var h = "";
            if (!d.CoBang) h += "<div class='klt-bao canh'><span>CSDL chưa có bảng kho tệp (HT_TEP_KHOI) — cần chạy script <b>DOCUMENTS/HeThong/KhoTep/khotep_thongminh_16-12.sql</b> trước khi tối ưu.</span></div>";
            // Trạng thái lượt hiện tại / gần nhất
            var giaiPhong = (t.ByteDaXet || 0) - (t.ByteSau || 0);
            h += "<div class='kt-dong'><span class='klt-nhan " + tinh[1] + "'>" + E(tinh[0]) + "</span><b>" + E(VIEC[t.Viec] || "Chưa có lượt nào") + "</b>" +
                (t.Nguoi ? "<span class='klt-phu'>· " + E(t.Nguoi) + "</span>" : "") + (t.BatDau ? "<span class='klt-phu'>· bắt đầu " + E(GIO(t.BatDau)) + (t.KetThuc ? " · xong " + E(GIO(t.KetThuc)) : "") + "</span>" : "") + "</div>";
            if (t.Viec) {
                var pt = t.TongTep ? Math.min(100, t.DaXet * 100 / t.TongTep) : (t.Tinh === "XONG" ? 100 : 0);
                h += "<div class='kt-dong'><div class='klt-thanh'><i style='width:" + pt.toFixed(1) + "%'></i></div><b>" + pt.toFixed(1).replace(".", ",") + " %</b><span class='klt-phu'>" + SO(t.DaXet) + " / " + SO(t.TongTep) + " tệp</span></div>" +
                    "<div class='kt-so4'>" +
                    "<div class='kt-o'><span>Dung lượng đã xét</span><b>" + DL(t.ByteDaXet) + "</b></div>" +
                    "<div class='kt-o'><span>Sau khi lưu mới</span><b>" + DL(t.ByteSau) + "</b></div>" +
                    "<div class='kt-o tot'><span>" + (t.Viec === "KIEMTHU" ? "Sẽ giải phóng (ước)" : "Đã giải phóng") + "</span><b>" + DL(giaiPhong) + " · " + PT(giaiPhong, t.ByteDaXet).toFixed(0) + " %</b></div>" +
                    "<div class='kt-o'><span>Nén · Trùng · Giữ nguyên · Lỗi</span><b>" + SO(t.SoNen) + " · " + SO(t.SoTrung) + " · " + SO(t.SoGiu) + " · " + SO(t.SoLoi) + "</b></div></div>" +
                    (t.SoDaToiUu ? "<div class='klt-phu'>" + SO(t.SoDaToiUu) + " tệp đã ở cách lưu mới từ lượt trước — bỏ qua.</div>" : "") +
                    (t.GhiChu ? "<div class='klt-phu'>" + E(t.GhiChu) + "</div>" : "") +
                    (t.Loi && t.Loi.length ? "<details><summary class='klt-phu'>Tệp lỗi / bỏ qua (" + t.Loi.length + ") — bản gốc giữ nguyên</summary><ul class='kt-loi'>" + t.Loi.map(function (x) { return "<li>" + E(x) + "</li>"; }).join("") + "</ul></details>" : "");
            }
            // Nút
            var nut = [];
            if (Q.CapNhat && !chay && !dung) nut.push("<button type='button' class='btn klt-b kt-kiemthu'><i class='fas fa-vial'></i>Kiểm thử (không đổi tệp)</button>");
            if (Q.Xoa && !chay && !dung) nut.push("<button type='button' class='btn klt-b nguy kt-batdau'" + (d.CoBang ? "" : " disabled") + "><i class='fas fa-compress-arrows-alt'></i>Bắt đầu tối ưu kho tệp cũ</button>");
            if (Q.CapNhat && chay) nut.push("<button type='button' class='btn klt-b kt-tamdung'><i class='fas fa-pause'></i>Tạm dừng</button>");
            if (Q.CapNhat && dung) nut.push("<button type='button' class='btn klt-b kt-tieptuc'><i class='fas fa-play'></i>Tiếp tục</button>");
            if (Q.CapNhat && (chay || dung)) nut.push("<button type='button' class='btn klt-b kt-dung'><i class='fas fa-stop'></i>Dừng hẳn</button>");
            if (Q.CapNhat && !chay && !dung && d.CoBang) nut.push("<button type='button' class='btn klt-b kt-doichieu' title='Đếm lại số tệp đang trỏ tới từng khối; khối không còn ai dùng quá 7 ngày được cách ly, 30 ngày mới xoá hẳn'><i class='fas fa-balance-scale'></i>Đối chiếu</button>");
            if (nut.length) h += "<div class='klt-hangnut sb-hang-nut'>" + nut.join("") + "</div>";
            if (!d.TrongGio && cd.ChiBanDem && !chay) h += "<div class='klt-phu'><i class='fas fa-moon'></i> Đang ngoài khung giờ " + cd.GioBatDau + ":00–" + cd.GioKetThuc + ":00 — «Bắt đầu» sẽ hỏi chạy ngay hay chờ tới đêm.</div>";
            // Kết quả kiểm thử gần nhất theo loại
            var bangTl = t.Viec && t.TheoLoai && Object.keys(t.TheoLoai).length ? t.TheoLoai : (kt && kt.TheoLoai);
            if (bangTl) h += "<div><div class='klt-phu' style='margin-bottom:4px'>" + (t.Viec && t.TheoLoai && Object.keys(t.TheoLoai).length ? "Theo loại tệp — lượt " + E(VIEC[t.Viec] || "") : "Kiểm thử gần nhất " + E(GIO(kt && kt.KetThuc)) + " (không đổi tệp)") + "</div>" + bangLoai(bangTl) + "</div>";
            // Cài đặt
            var ro = Q.CapNhat ? "" : " disabled";
            h += "<details class='kt-caidat'" + (d.CoBang && !t.Viec ? " open" : "") + "><summary class='klt-phu' style='cursor:pointer;min-height:32px;display:flex;align-items:center'><i class='fas fa-sliders-h' style='margin-right:6px'></i>Cài đặt tối ưu</summary>" +
                "<div class='kt-cd' style='margin-top:8px'>" +
                "<label class='kt-rong2'>Ảnh (JPG / PNG / BMP)<select class='kt-anh'" + ro + ">" + Object.keys(ANH).map(function (k) { return "<option value='" + k + "'" + (cd.CheDoAnh === k ? " selected" : "") + ">" + E(ANH[k]) + "</option>"; }).join("") + "</select></label>" +
                "<label class='kt-chk'><input type='checkbox' class='kt-bandem'" + (cd.ChiBanDem ? " checked" : "") + ro + "/>Chỉ chạy ban đêm</label>" +
                "<label class='kt-chk'><input type='checkbox' class='kt-tudong'" + (cd.TuDongHangDem ? " checked" : "") + ro + "/>Tự động hằng đêm (tệp mới tải lên)</label>" +
                "<label>Giờ bắt đầu<input type='number' min='0' max='23' class='kt-gbd' value='" + (cd.GioBatDau == null ? 22 : cd.GioBatDau) + "'" + ro + "/></label>" +
                "<label>Giờ kết thúc<input type='number' min='0' max='23' class='kt-gkt' value='" + (cd.GioKetThuc == null ? 6 : cd.GioKetThuc) + "'" + ro + "/></label>" +
                "<label>Số tệp mỗi lô (20–50)<input type='number' min='20' max='50' class='kt-lo' value='" + (cd.CoLo || 30) + "'" + ro + "/></label>" +
                "<label>Nghỉ giữa lô (giây)<input type='number' min='0' max='60' class='kt-nghi' value='" + (cd.NghiGiayGiuaLo == null ? 2 : cd.NghiGiayGiuaLo) + "'" + ro + "/></label>" +
                "<label>Bỏ qua tệp mới hơn (giờ)<input type='number' min='0' max='720' class='kt-cho' value='" + (cd.ChoGio == null ? 24 : cd.ChoGio) + "'" + ro + "/></label>" +
                "<label>Chạy song song<input type='number' min='1' max='4' class='kt-ss' value='" + (cd.SongSong || 2) + "'" + ro + "/></label>" +
                (Q.CapNhat ? "<div class='kt-rong2 klt-hangnut'><button type='button' class='btn klt-b kt-luu'><i class='fas fa-save'></i>Lưu cài đặt</button><span class='klt-phu kt-luubao'></span></div>" : "") +
                "<div class='kt-rong2 klt-phu'>Không đụng: " + E((d.ThuMucBo || []).join(", ")) + ".</div></div></details>";
            $k.find(".kt-ct").html(h);
            clearTimeout(hen);
            if (chay || dung) hen = setTimeout(function () { if ($.contains(document, $k[0]) && !document.hidden) nap(); else if ($.contains(document, $k[0])) hen = setTimeout(nap, 5000); }, chay ? 2000 : 8000);
        }
        function bao(m) { $k.find(".kt-ct").prepend("<div class='klt-bao loi'><b>Không thực hiện được:</b> <span>" + E(m) + "</span></div>"); }
        function nap() { get("tep-trang-thai").done(ve).fail(function (m) { $k.find(".kt-ct").html("<div class='klt-bao loi'><b>Không đọc được trạng thái:</b> <span>" + E(m) + "</span></div>"); }); }
        function lam(lenh, body) { return post(lenh, body).done(ve).fail(bao); }

        $k.on("click", ".kt-nap", nap);
        $k.on("click", ".kt-kiemthu", function () { $(this).prop("disabled", true); lam("tep-kiem-thu"); });
        $k.on("click", ".kt-tamdung", function () { lam("tep-tam-dung"); });
        $k.on("click", ".kt-tieptuc", function () { lam("tep-tiep-tuc"); });
        $k.on("click", ".kt-dung", function () { lam("tep-dung"); });
        $k.on("click", ".kt-doichieu", function () { lam("tep-doi-chieu"); });
        $k.on("click", ".kt-batdau", function () {
            var cd = (du && du.CaiDat) || {}, kt = du && du.KiemThuCuoi, ngoaiGio = du && cd.ChiBanDem && !du.TrongGio;
            var tom = kt ? "<div>Kiểm thử gần nhất (" + E(GIO(kt.KetThuc)) + "): " + SO(kt.TongTep) + " tệp, " + DL(kt.ByteDaXet) + " → " + DL(kt.ByteSau) + " — giải phóng khoảng <b>" + DL(kt.ByteDaXet - kt.ByteSau) + "</b>.</div>" : "<div class='klt-bao canh'><span>Chưa chạy «Kiểm thử» — nên chạy trước để biết sẽ giảm bao nhiêu.</span></div>";
            var html = tom + "<div>Chế độ ảnh: <b>" + E(ANH[cd.CheDoAnh] || cd.CheDoAnh) + "</b>.</div>" +
                "<div>Tệp gốc chỉ bị xoá <b>sau khi</b> bản mới đã kiểm SHA-256 và ghi CSDL. Tệp lỗi giữ nguyên. Đường dẫn cũ vẫn mở được.</div>" +
                (ngoaiGio ? "<label class='kt-chk' style='display:flex;gap:8px;align-items:center;margin:0'><input type='checkbox' class='kt-ngay'/>Chạy ngay (đang ngoài khung giờ " + cd.GioBatDau + ":00–" + cd.GioKetThuc + ":00; bỏ chọn = chờ tới đêm)</label>" : "");
            var chayNgay = !ngoaiGio;
            $(document).one("change.ktNgay", ".kt-ngay", function () { chayNgay = this.checked; });
            xacNhan("Bắt đầu tối ưu kho tệp cũ", html, "TOIUU", "Bắt đầu").done(function () { lam("tep-bat-dau", { XacNhan: "TOIUU", ChayNgay: chayNgay }); }).always(function () { $(document).off("change.ktNgay"); });
        });
        $k.on("click", ".kt-luu", function () {
            var cd = $.extend({}, (du && du.CaiDat) || {}, {
                CheDoAnh: $k.find(".kt-anh").val(), ChiBanDem: $k.find(".kt-bandem").is(":checked"), TuDongHangDem: $k.find(".kt-tudong").is(":checked"),
                GioBatDau: +$k.find(".kt-gbd").val(), GioKetThuc: +$k.find(".kt-gkt").val(), CoLo: +$k.find(".kt-lo").val(),
                NghiGiayGiuaLo: +$k.find(".kt-nghi").val(), ChoGio: +$k.find(".kt-cho").val(), SongSong: +$k.find(".kt-ss").val()
            });
            var $b = $(this).prop("disabled", true);
            post("tep-cai-dat", cd).done(function (d) { ve(d); $k.find(".kt-caidat").prop("open", true); $k.find(".kt-luubao").text("Đã lưu."); })
                .fail(function (m) { $b.prop("disabled", false); $k.find(".kt-luubao").text(m); });
        });
        $.getJSON("/CauHinhHeThong/KhoLuuTruApi/quyen").done(function (r) { Q = (r && r.Data) || Q; }).always(nap);
        return { napLai: nap };
    }

    w.SBKhoTep = { mount: mount };
})(window, jQuery);

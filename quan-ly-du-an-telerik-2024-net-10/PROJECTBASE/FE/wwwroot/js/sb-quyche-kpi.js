/* SBQuyCheKPI — Trang Quy chế Lương – Thưởng & cách tính KPI (công khai, chỉ đọc).
   Bước 2 (08/12/2026). Mọi hệ số/tham số BIND ĐỘNG từ API POST /ThongTinNhanSu/DtApi/quy-che
   (BE api/diemthang/quy-che → thang điểm đang áp dụng, sửa ở Cấu hình chung — KHÔNG hardcode).
   SBQuyCheKPI.trang(sel): dựng mục lục + 5 phần + Interactive Calculator "Giờ công hiệu suất".
   Công thức: Giờ công hiệu suất = Giờ dự kiến × Hệ số Độ khó × Hệ số Tiến độ × Hệ số Chất lượng — CHỈ khi thang điểm bật $.gioHieuSuat.bat;
   tắt (11/12/2026, DEV + PROD) → giờ đã ghi (được duyệt) × Độ khó, ẩn bảng Tiến độ / Chất lượng và 2 ô trong máy tính thử. */
(function () {
    "use strict";

    function api(id, d) {
        return fetch("/ThongTinNhanSu/DtApi/" + id, { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(d || {}) })
            .then(function (r) { return r.json(); })
            .then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Lỗi máy chủ"); return j.Data; });
    }
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function num(n, k) { n = Number(n); if (!isFinite(n)) n = 0; return n.toLocaleString("vi-VN", { maximumFractionDigits: k == null ? 2 : k }); }
    function tien(n) { return Math.round(Number(n) || 0).toLocaleString("vi-VN") + " đ"; }
    /* getter không phân biệt hoa/thường (đề phòng BE đổi casing) */
    function gi(o, k) { if (!o || typeof o !== "object") return undefined; if (k in o) return o[k]; var lk = k.toLowerCase(); for (var p in o) if (p.toLowerCase() === lk) return o[p]; return undefined; }
    /* 11/12/2026: cờ $.gioHieuSuat.bat của thang điểm đang áp dụng (cfg.ThamSo) — giống sp_DIEMTHANG_Tinh: chỉ "true" mới nhân Tiến độ × Chất lượng.
       Tắt → giờ công hiệu suất = giờ đã ghi (đã duyệt) × hệ số Độ khó; tiến độ / chất lượng tính vào điểm KPI tháng (cộng / trừ), không nhân giờ. */
    function ghsBat(cfg) { var g = gi(gi(cfg, "ThamSo") || {}, "gioHieuSuat"); return !!g && gi(g, "bat") === true; }
    function heso(x) { x = Number(x); return isFinite(x) ? "× " + num(x, 2) : "—"; }

    /* ---------- dựng HTML từng phần ---------- */
    function phanThuNhap() {
        return '<div class="qck-sec" id="qck-1"><h2><span class="n">1</span>Thu nhập của bạn gồm những gì?</h2>' +
            '<p>Thu nhập hằng tháng được chia minh bạch thành ba phần — phần nào gắn với <b>đóng góp thực tế</b> thì càng làm tốt càng được nhiều:</p>' +
            '<div class="qck-3">' +
            '<div class="qck-card"><h4><i class="fas fa-shield-alt"></i> 1. Lương cơ bản</h4><p>Phần cố định theo bậc lương / vị trí việc làm và hợp đồng. Ổn định hằng tháng, không phụ thuộc khối lượng.</p></div>' +
            '<div class="qck-card"><h4><i class="fas fa-plus-circle"></i> 2. Phụ cấp</h4><p>Cơm trưa, xăng xe, trách nhiệm… theo chính sách công ty và thực tế đi làm trong tháng.</p></div>' +
            '<div class="qck-card"><h4><i class="fas fa-award"></i> 3. Thưởng theo đóng góp</h4><p>Chia từ quỹ thưởng theo <b>điểm đóng góp</b> (giờ công hiệu suất × điểm KPI tháng ÷ 100 — tức điểm tích luỹ). Đây là phần thưởng cho hiệu quả — xem cách tính bên dưới.</p></div>' +
            '</div>' +
            '<div class="qck-note"><i class="fas fa-info-circle"></i> Quy chế này tập trung giải thích <b>phần 3 — thưởng theo đóng góp</b> và cách đo lường đóng góp bằng <b>Giờ công hiệu suất</b>.</div></div>';
    }

    function bangDoKho(doKho) {
        var ten = { 1: "Rất dễ / lặp lại", 2: "Dễ", 3: "Trung bình (chuẩn)", 4: "Khó", 5: "Rất khó / đòi hỏi chuyên môn cao" };
        var r = (doKho || []).map(function (x) {
            var m = gi(x, "muc"), h = gi(x, "he_so");
            return "<tr><td class=\"s\">" + e(m) + " ★</td><td>" + e(ten[m] || ("Mức " + m)) + "</td><td class=\"s\">" + heso(h) + "</td></tr>";
        }).join("");
        return '<h3>a) Hệ số Độ khó (chấm sao công việc)</h3><table class="qck-bang"><thead><tr><th style="width:90px">Mức</th><th>Ý nghĩa</th><th style="width:110px">Hệ số</th></tr></thead><tbody>' +
            (r || '<tr><td colspan="3">—</td></tr>') + "</tbody></table>";
    }
    function bangTienDo(td) {
        var rows = [
            ["Hoàn thành sớm hạn", gi(td, "som")],
            ["Đúng hạn", gi(td, "dung")],
            ["Trễ 1–3 ngày", gi(td, "tre_1_3")],
            ["Trễ trên 3 ngày", gi(td, "tre_gt_3")]
        ].map(function (x) { return "<tr><td>" + e(x[0]) + '</td><td class="s">' + heso(x[1]) + "</td></tr>"; }).join("");
        return '<h3>b) Hệ số Tiến độ (so hạn giao việc)</h3><table class="qck-bang"><thead><tr><th>Mức hoàn thành</th><th style="width:110px">Hệ số</th></tr></thead><tbody>' + rows + "</tbody></table>";
    }
    function bangChatLuong(cl) {
        var rows = [
            ["Đạt ngay lần đầu (không lỗi)", gi(cl, "pass_lan1")],
            ["Bị 1 lỗi phải sửa", gi(cl, "loi_1")],
            ["Bị từ 2 lỗi trở lên", gi(cl, "loi_tu_2")]
        ].map(function (x) { return "<tr><td>" + e(x[0]) + '</td><td class="s">' + heso(x[1]) + "</td></tr>"; }).join("");
        return '<h3>c) Hệ số Chất lượng (số lỗi khi nghiệm thu)</h3><table class="qck-bang"><thead><tr><th>Kết quả nghiệm thu</th><th style="width:110px">Hệ số</th></tr></thead><tbody>' + rows + "</tbody></table>";
    }

    function phanGioHS(cfg) {
        var ghs = gi(cfg, "GioHieuSuat") || {};
        var mt = gi(cfg, "MienTru") || {};
        var scope = gi(mt, "ScopeChange");
        var phucTra = Number(gi(cfg, "PhucTraNgay")) || 0;
        var bat = ghsBat(cfg);
        var ct = bat ? (gi(cfg, "CongThuc") || "Giờ công hiệu suất = Giờ dự kiến × Hệ số Độ khó × Hệ số Tiến độ × Hệ số Chất lượng")
                     : "Giờ công hiệu suất = Giờ đã ghi trên công việc (được duyệt) × Hệ số Độ khó";
        return '<div class="qck-sec" id="qck-2"><h2><span class="n">2</span>Giờ công hiệu suất được tính thế nào?</h2>' +
            (bat ? '<p>Mỗi công việc có một lượng <b>giờ dự kiến</b> (định mức). Khi hoàn thành, giờ đó được nhân với ba hệ số phản ánh độ khó, tiến độ và chất lượng:</p>'
                 : '<p>Giờ bạn ghi trên công việc cấp cuối, sau khi được duyệt, được nhân với <b>hệ số độ khó</b> (chấm sao). <b>Tiến độ và chất lượng</b> không nhân vào giờ mà được tính vào <b>điểm KPI tháng</b> (đúng / sớm hạn được cộng, trễ hạn / lỗi bị trừ) — xem phần Điểm KPI bên dưới.</p>') +
            '<div class="qck-ct">' + e(ct) + "</div>" +
            bangDoKho(gi(ghs, "DoKho")) + (bat ? bangTienDo(gi(ghs, "TienDo")) + bangChatLuong(gi(ghs, "ChatLuong")) : "") +
            '<div class="qck-note"><i class="fas fa-balance-scale"></i> <b>Công bằng khi phát sinh ngoài dự kiến:</b> ' +
            (scope === false
                ? "thay đổi phạm vi (ScopeChange) hiện <b>vẫn tính</b> vào tiến độ theo cấu hình đang áp dụng."
                : "nếu việc bị thay đổi phạm vi (ScopeChange) do yêu cầu mới, phần trễ do đó <b>được miễn trừ</b> — " + (bat ? "không trừ hệ số tiến độ của bạn." : "không tính trễ hạn, không trừ điểm KPI của bạn.")) +
            (phucTra > 0 ? " Bạn có quyền <b>phúc tra / khiếu nại trong " + num(phucTra, 0) + " ngày</b> nếu thấy đánh giá chưa đúng." : "") +
            "</div>" +
            /* Chừa sẵn cho Bước thuật toán tiếp theo: đóng góp quản lý/vận hành */
            '<h3>d) Đóng góp quản lý / vận hành <span style="font-weight:400;opacity:.7;font-size:12px">(đang hoàn thiện)</span></h3>' +
            '<p style="opacity:.85">Ngoài giờ làm trực tiếp, các đóng góp như <b>duyệt việc, quản lý chấm công, điều phối tổ/đội, kiểm tra chất lượng</b>… cũng được ghi nhận thành giờ công hiệu suất theo một bộ hệ số riêng. Phần này sẽ được công bố hệ số cụ thể trong bản cập nhật quy chế sắp tới.</p>' +
            "</div>";
    }

    function phanDiem(cfg) {
        var ts = gi(cfg, "ThamSo") || {};
        var cong = gi(ts, "cong") || [], tru = gi(ts, "tru") || [], phuLuc = gi(ts, "phuLuc") || [];
        var xl = gi(cfg, "XepLoai") || [];
        function dong(arr, dau, mau) {
            if (!arr || !arr.length) return "";
            return arr.map(function (x) {
                var t = gi(x, "ten") || gi(x, "moTa") || gi(x, "ma") || "";
                var d = gi(x, "diem"); if (d == null) d = gi(x, "soDiem");
                return "<tr><td>" + e(t) + '</td><td class="s" style="color:' + mau + '">' + dau + num(Math.abs(Number(d) || 0), 2) + "</td></tr>";
            }).join("");
        }
        var rowsCong = dong(cong, "+", "#15803d"), rowsTru = dong(tru, "−", "#b91c1c"), rowsPL = dong(phuLuc, "±", "#b45309");
        var bangCT = (rowsCong || rowsTru || rowsPL)
            ? '<table class="qck-bang"><thead><tr><th>Tiêu chí</th><th style="width:110px">Điểm</th></tr></thead><tbody>' + rowsCong + rowsTru + rowsPL + "</tbody></table>"
            : '<p class="qck-note">Chi tiết tiêu chí cộng/trừ theo thang điểm đang áp dụng — xem màn “Điểm đánh giá” của bạn.</p>';
        var rowsXL = (xl || []).map(function (x) {
            var ma = gi(x, "ma"), tenX = gi(x, "ten") || "", tu = gi(x, "tu"), hq = gi(x, "heQua") || "";
            return "<tr><td class=\"s\">" + e(ma) + "</td><td>" + e(tenX) + "</td><td class=\"s\">" + (tu != null && tu > -100 ? "≥ " + num(tu, 0) : "—") + "</td><td>" + e(hq) + "</td></tr>";
        }).join("");
        return '<div class="qck-sec" id="qck-3"><h2><span class="n">3</span>Điểm đánh giá tháng & điểm tích luỹ</h2>' +
            "<p>Mỗi tháng bắt đầu từ <b>100 điểm</b>, cộng/trừ theo tiêu chí dưới đây. Điểm tháng quyết định xếp loại; <b>điểm tích luỹ = giờ công đã duyệt × điểm tháng ÷ 100</b> — đây là căn cứ chia thưởng cuối năm.</p>" +
            bangCT +
            (rowsXL ? '<h3>Xếp loại tháng</h3><table class="qck-bang"><thead><tr><th style="width:70px">Loại</th><th>Tên</th><th style="width:90px">Từ điểm</th><th>Ý nghĩa</th></tr></thead><tbody>' + rowsXL + "</tbody></table>" : "") +
            "</div>";
    }

    function phanThuong(cfg) {
        var quy = gi(cfg, "Quy") || {};
        var tyTrich = Number(gi(quy, "BeDuAn_TyLeTrich")) || 0;
        var giuBH = Number(gi(quy, "GiuBaoHanh_Thang")) || 0;
        var beChung = Number(gi(quy, "BeChung_TyLe")) || 0;
        var chuKy = gi(quy, "ChuKyChia") || "QUY";
        var luongMin = Number(gi(quy, "LuongMinThang")) || 0;
        var tenCK = { QUY: "theo Quý", NAM: "theo Năm", THANG: "theo Tháng", SAUTHANG: "theo 6 tháng" };
        return '<div class="qck-sec" id="qck-4"><h2><span class="n">4</span>Quỹ thưởng chia như thế nào? (2 bể)</h2>' +
            '<div class="qck-3">' +
            '<div class="qck-card"><h4><i class="fas fa-project-diagram"></i> Bể 1 — Thưởng riêng dự án</h4>' +
            "<p>Trích <b>" + num(tyTrich, 1) + "%</b> lợi nhuận thực thu của dự án, chia cho những người tham gia <b>theo điểm đóng góp</b> (tổng giờ công hiệu suất tại dự án đó).</p>" +
            (giuBH > 0 ? '<p style="opacity:.85"><i class="far fa-clock"></i> Giữ lại <b>' + num(giuBH, 0) + " tháng</b> bảo hành, chi nốt sau khi dự án qua kỳ bảo hành.</p>" : "") + "</div>" +
            '<div class="qck-card"><h4><i class="fas fa-building"></i> Bể 2 — Quỹ chung công ty</h4>' +
            "<p>" + (beChung > 0 ? "Trích <b>" + num(beChung, 1) + "%</b> lợi nhuận chung, " : "Quỹ chung, ") + "chia định kỳ <b>" + e(tenCK[chuKy] || chuKy) + "</b> theo tổng giờ công hiệu suất toàn công ty — gồm cả các bộ phận gián tiếp (quản lý, vận hành, back-office).</p></div>" +
            '<div class="qck-card"><h4><i class="fas fa-user-check"></i> Điều kiện & bảo vệ</h4>' +
            (luongMin > 0 ? "<p>Đảm bảo thu nhập tối thiểu <b>" + tien(luongMin) + "/tháng</b> trước khi tính thưởng.</p>" : "") +
            "<p>Thưởng chỉ <b>công khai đến từng người khi công ty quyết định công bố</b> — trước đó chỉ người có quyền và quản lý trực tiếp theo dõi.</p></div>" +
            "</div>" +
            '<div class="qck-note"><i class="fas fa-lightbulb"></i> Điểm đóng góp của bạn càng cao (làm nhiều việc khó, đúng hạn, ít lỗi) thì <b>tỷ lệ chia trong cả hai bể</b> càng lớn.</div>' +
            "</div>";
    }

    function phanMinhBach(cfg) {
        return '<div class="qck-sec" id="qck-5"><h2><span class="n">5</span>Minh bạch & điều chỉnh</h2>' +
            "<ul class=\"qck-ds\" style=\"margin:0;padding-left:18px;line-height:1.7\">" +
            "<li><b>Không sửa hồi tố tháng đã chốt/đã chi.</b> Nếu phát hiện sai sót sau khi chốt, điều chỉnh được ghi vào <b>kỳ hiện tại</b> (sổ đối trừ), không thay đổi số liệu lịch sử.</li>" +
            "<li><b>Mọi điều chỉnh tay đều lưu lịch sử</b> (ai, khi nào, lý do) và <b>có thể phục hồi</b> về bản gốc.</li>" +
            "<li><b>Số liệu lấy trực tiếp</b> từ giờ công đã duyệt và chấm sao công việc — không nhập lại thủ công, hạn chế sai lệch.</li>" +
            "<li>Thang điểm & các hệ số trên trang này <b>áp dụng theo ngày hiệu lực</b>; khi công ty cập nhật, các tháng cũ vẫn giữ nguyên hệ số của kỳ đó.</li>" +
            "</ul></div>";
    }

    function phanCalc(cfg) {
        var ghs = gi(cfg, "GioHieuSuat") || {};
        var doKho = gi(ghs, "DoKho") || [], td = gi(ghs, "TienDo") || {}, cl = gi(ghs, "ChatLuong") || {};
        var optDK = (doKho || []).map(function (x) { var m = gi(x, "muc"), h = Number(gi(x, "he_so")) || 1; return '<option value="' + h + '"' + (m === 3 ? " selected" : "") + ">" + e(m) + " ★ (× " + num(h, 2) + ")</option>"; }).join("");
        function o(v, t, sel) { v = Number(v) || 0; return '<option value="' + v + '"' + (sel ? " selected" : "") + ">" + e(t) + " (× " + num(v, 2) + ")</option>"; }
        var optTD = o(gi(td, "som"), "Sớm hạn") + o(gi(td, "dung"), "Đúng hạn", true) + o(gi(td, "tre_1_3"), "Trễ 1–3 ngày") + o(gi(td, "tre_gt_3"), "Trễ > 3 ngày");
        var optCL = o(gi(cl, "pass_lan1"), "Đạt lần đầu", true) + o(gi(cl, "loi_1"), "1 lỗi") + o(gi(cl, "loi_tu_2"), "≥ 2 lỗi");
        var bat = ghsBat(cfg);
        return '<div class="qck-sec" id="qck-6"><h2><span class="n"><i class="fas fa-calculator" style="font-size:13px"></i></span>Tự tính thử — Giờ công hiệu suất</h2>' +
            (bat ? '<p>Nhập số giờ dự kiến của một công việc và chọn các mức — kết quả cập nhật ngay:</p>' : '<p>Nhập số giờ của một công việc và chọn độ khó — kết quả cập nhật ngay:</p>') +
            '<div class="qck-calc">' +
            '<div><label>' + (bat ? "Giờ dự kiến (định mức)" : "Giờ đã ghi (được duyệt)") + '</label><input type="number" id="qcGio" min="0" step="0.5" value="8"></div>' +
            '<div><label>Độ khó</label><select id="qcDK">' + (optDK || '<option value="1">Trung bình (× 1.00)</option>') + "</select></div>" +
            (bat ? '<div><label>Tiến độ</label><select id="qcTD">' + optTD + "</select></div>" +
                   '<div><label>Chất lượng</label><select id="qcCL">' + optCL + "</select></div>" : "") +
            '<div class="qck-kq"><small>Giờ công hiệu suất được ghi nhận</small><b id="qcKQ">—</b><small id="qcCT"></small></div>' +
            "</div></div>";
    }

    function ganCalc(root) {
        var gio = root.querySelector("#qcGio"), dk = root.querySelector("#qcDK"), td = root.querySelector("#qcTD"), cl = root.querySelector("#qcCL");
        var kq = root.querySelector("#qcKQ"), ct = root.querySelector("#qcCT");
        if (!gio || !kq) return;
        function tinh() {
            var g = Number(gio.value) || 0, a = Number(dk.value) || 1, b = td ? (Number(td.value) || 1) : 1, c = cl ? (Number(cl.value) || 1) : 1;
            var r = g * a * b * c;
            kq.textContent = num(r, 2) + " giờ";
            ct.textContent = num(g, 2) + " × " + num(a, 2) + (td ? " × " + num(b, 2) : "") + (cl ? " × " + num(c, 2) : "");
        }
        [gio, dk, td, cl].forEach(function (el) { if (!el) return; el.addEventListener("input", tinh); el.addEventListener("change", tinh); });
        tinh();
    }

    function mucLuc(cfg) {
        var pb = gi(cfg, "PhienBan"), hl = gi(cfg, "HieuLucTu");
        var hlTxt = "";
        if (hl) { var dd = new Date(hl); if (!isNaN(dd)) hlTxt = dd.toLocaleDateString("vi-VN"); }
        var muc = [
            ["qck-1", "1. Thu nhập gồm những gì"],
            ["qck-2", "2. Giờ công hiệu suất"],
            ["qck-3", "3. Điểm đánh giá & tích luỹ"],
            ["qck-4", "4. Chia thưởng (2 bể)"],
            ["qck-5", "5. Minh bạch & điều chỉnh"],
            ["qck-6", "➗ Tự tính thử"]
        ];
        return '<div class="qck-toc"><b>Mục lục</b>' +
            muc.map(function (x, i) { return '<a href="#' + x[0] + '" data-go="' + x[0] + '"' + (i === 0 ? ' class="on"' : "") + ">" + e(x[1]) + "</a>"; }).join("") +
            '<div class="qck-pb"><i class="fas fa-certificate"></i> Bản áp dụng: <b>' + e(pb || "hiện hành") + "</b>" + (hlTxt ? "<br>Hiệu lực từ " + e(hlTxt) : "") + "</div></div>";
    }

    function ganMucLuc(root) {
        var links = [].slice.call(root.querySelectorAll(".qck-toc a[data-go]"));
        links.forEach(function (a) {
            a.addEventListener("click", function (ev) {
                ev.preventDefault();
                var t = root.querySelector("#" + a.getAttribute("data-go"));
                if (t) t.scrollIntoView({ behavior: "smooth", block: "start" });
            });
        });
        // scrollspy nhẹ
        var secs = [].slice.call(root.querySelectorAll(".qck-sec[id]"));
        if ("IntersectionObserver" in window && secs.length) {
            var io = new IntersectionObserver(function (es) {
                es.forEach(function (en) {
                    if (en.isIntersecting) {
                        links.forEach(function (a) { a.classList.toggle("on", a.getAttribute("data-go") === en.target.id); });
                    }
                });
            }, { rootMargin: "-10% 0px -70% 0px", threshold: 0 });
            secs.forEach(function (s) { io.observe(s); });
        }
    }

    function trang(sel, opt) {
        opt = opt || {};
        var root = typeof sel === "string" ? document.querySelector(sel) : sel;
        if (!root) return;
        root.innerHTML = '<div class="qck-sec" style="grid-column:1/-1">Đang tải quy chế…</div>';
        return api("quy-che", { Nam: opt.nam, Thang: opt.thang }).then(function (cfg) {
            cfg = cfg || {};
            root.innerHTML = mucLuc(cfg) +
                '<div class="qck-noidung">' +
                phanThuNhap() + phanGioHS(cfg) + phanDiem(cfg) + phanThuong(cfg) + phanMinhBach(cfg) + phanCalc(cfg) +
                "</div>";
            ganCalc(root); ganMucLuc(root);
        }).catch(function (err) {
            root.innerHTML = '<div class="qck-sec" style="grid-column:1/-1;color:var(--color-danger-text, #b91c1c)"><i class="fas fa-exclamation-triangle"></i> Không tải được quy chế: ' + e(err && err.message) + "</div>";
        });
    }

    window.SBQuyCheKPI = { trang: trang };
})();

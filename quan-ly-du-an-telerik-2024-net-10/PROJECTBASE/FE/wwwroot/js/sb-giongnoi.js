/* =====================================================================================================
   HỎI BẰNG GIỌNG NÓI + TÌM BẰNG AI cho MỌI ô tìm kiếm (14/12/2026, chủ dự án: «tích hợp hỏi bằng giọng nói trong toàn bộ các ô tìm kiếm
   và tìm kiếm bằng mô hình AI đang có»). Nạp ở _Layout — không sửa từng màn.
   - Bấm vào ô tìm bất kỳ (ô search, ô có chữ «Tìm / Lọc / Tra cứu», thanh tìm đầu trang, bảng Ctrl+K, ô tìm lưới Kendo) → dưới ô hiện
     viên nhỏ «🎤 Nói · ✨ AI» (nổi, không chèn vào bố cục màn → không làm lệch / chồng nút). Phím tắt: Alt+M nói, Alt+I tìm bằng AI.
   - 🎤 Nói: nhận dạng tiếng Việt bằng trình duyệt (Web Speech API, vi-VN); chữ hiện dần trong ô, nói xong tự bấm tìm (Enter) như gõ tay.
     Trình duyệt không hỗ trợ (Firefox) → không hiện nút Nói. Lưu ý: Chrome / Edge gửi âm thanh tới máy chủ nhận dạng của Google / Microsoft
     — tắt cho cả công ty: localStorage «sbGiongNoi» = «tat» hoặc đặt data-no-mic trên ô.
   - (14/12 duyệt) 🎤 Nói ở MỌI ô tìm; ✨ AI CHỈ ở ô tìm chung (thanh đầu trang #sbAiQuick, Ctrl+K); quản trị tắt giọng nói cả công ty ở Cấu hình chung
     (AI_CONGVIEC.GiongNoi, /Home/GiongNoiBat); điện thoại chỉ hiện biểu tượng.
   - ✨ AI: gửi câu trong ô tới bảng lệnh Ctrl+K «Tìm bằng AI» (sb-khung.js → /Home/TroLyTim → BE trolyai-tim, AI theo «Thứ tự gọi» ở
     Cấu hình chung: Claude → Google → ChatGPT). Không có khung mới → mở trợ lý «Hỏi AI» (sb-ai.js).
   ===================================================================================================== */
(function (w, d) {
    "use strict";
    if (w.SBGiongNoi) return;
    var SR = w.SpeechRecognition || w.webkitSpeechRecognition;
    var TAT = (function () { try { return localStorage.getItem("sbGiongNoi") === "tat"; } catch (e) { return false; } })();
    var CHU = /t[iìí]m|tra c[ứu]u|l[ọo]c|search|filter|truy v[ấa]n/i;
    var ID_BIET = { sbAiQuick: 1, sbTimItem: 1, TextSearch: 1 };
    // 14/12 (chủ dự án duyệt đề xuất): ✨ AI chỉ ở ô tìm CHUNG (thanh đầu trang, Ctrl+K) — ô lọc riêng của màn chỉ lọc bảng trước mặt, AI ở đó gây hiểu nhầm
    function laOChung(el) { return !!el && (el.id === "sbAiQuick" || el.id === "sbTimItem" || el.classList.contains("sbk-pl__o")); }
    // công tắc «Cho dùng giọng nói» (Cấu hình chung › Claude hỗ trợ công việc) — hỏi máy chủ 1 lần, nhớ 10 phút trong phiên
    var giongBat = (function () { try { var x = JSON.parse(sessionStorage.getItem("sbGiongNoiBat") || "null"); return x && x.het > Date.now() ? x.bat : null; } catch (e) { return null; } })();
    var dangHoi = false;
    function hoiCongTac() {
        if (giongBat !== null || dangHoi || !SR || TAT || !w.fetch) return;
        dangHoi = true;
        fetch("/Home/GiongNoiBat", { method: "POST", credentials: "same-origin", headers: { "X-Requested-With": "XMLHttpRequest" } })
            .then(function (r) { return r.ok ? r.json() : null; })
            .then(function (j) { giongBat = !(j && j.Data && j.Data.Bat === false); })
            .catch(function () { giongBat = true; })
            .then(function () { dangHoi = false; try { sessionStorage.setItem("sbGiongNoiBat", JSON.stringify({ bat: giongBat, het: Date.now() + 600000 })); } catch (e) { } if (o) hien(o); });
    }
    function coNoi() { return !!SR && !TAT && giongBat !== false; }

    function laOTim(el) {
        if (!el || el.tagName !== "INPUT" || el.readOnly || el.disabled || el.hasAttribute("data-no-mic")) return false;
        var t = (el.getAttribute("type") || "text").toLowerCase();
        if (t !== "text" && t !== "search") return false;
        if (el.closest(".k-datepicker, .k-datetimepicker, .k-numerictextbox, .k-dropdownlist, [data-no-mic]")) return false;
        if (t === "search" || ID_BIET[el.id] || el.classList.contains("sbk-pl__o") || el.closest(".sb-otim, .k-grid-search, .k-grid-toolbar")) return true;
        return CHU.test([el.placeholder, el.getAttribute("aria-label"), el.id, el.name, el.className, el.title].join(" "));
    }

    var vien = null, nutNoi = null, nutAi = null, o = null, nghe = null, an = null;
    function tao() {
        vien = d.createElement("div"); vien.className = "sbgn"; vien.hidden = true; vien.setAttribute("role", "toolbar"); vien.setAttribute("aria-label", "Tìm bằng giọng nói / AI");
        vien.innerHTML = (SR && !TAT ? "<button type='button' class='sbgn__nut' data-gn='noi' title='Nói để tìm (Alt+M)'><i class='fas fa-microphone' aria-hidden='true'></i><span>Nói</span></button>" : "") +
            "<button type='button' class='sbgn__nut' data-gn='ai' title='Tìm bằng AI — hiểu câu tự nhiên (Alt+I)'><i class='fas fa-magic' aria-hidden='true'></i><span>AI</span></button>";
        d.body.appendChild(vien);
        nutNoi = vien.querySelector("[data-gn='noi']"); nutAi = vien.querySelector("[data-gn='ai']");
        vien.addEventListener("mousedown", function (e) { e.preventDefault(); });   // giữ con trỏ trong ô
        vien.addEventListener("click", function (e) {
            var b = e.target.closest("[data-gn]"); if (!b) return;
            if (b.getAttribute("data-gn") === "noi") batNoi(); else timAI();
        });
    }
    function datCho() {
        if (!o || !vien) return;
        var r = o.getBoundingClientRect();
        if (!r.width || r.bottom < 0 || r.top > innerHeight) { vien.hidden = true; return; }
        vien.hidden = false;
        var cao = vien.offsetHeight || 34, rong = vien.offsetWidth || 120;
        var top = r.bottom + 4; if (top + cao > innerHeight - 4) top = r.top - cao - 4;
        vien.style.top = Math.max(4, top) + "px";
        vien.style.left = Math.max(4, Math.min(innerWidth - rong - 4, r.right - rong)) + "px";
    }
    function hien(el) {
        if (!vien) tao();
        clearTimeout(an); o = el;
        hoiCongTac();
        if (nutNoi) nutNoi.hidden = !coNoi() || giongBat === null;
        nutAi.hidden = !laOChung(el);
        if ((!nutNoi || nutNoi.hidden) && nutAi.hidden) { vien.hidden = true; return; }
        // ô nằm trong lớp phủ (bảng lệnh, cửa sổ) → viên nổi phải nằm trên lớp đó
        var z = 1060, p = el; while (p && p !== d.body) { var zi = parseInt(getComputedStyle(p).zIndex, 10); if (zi > z) z = zi; p = p.parentElement; }
        vien.style.zIndex = String(z + 2);
        datCho();
    }
    function giauSau() { clearTimeout(an); an = setTimeout(function () { if (!nghe && vien) { vien.hidden = true; o = null; } }, 180); }

    // ---------- đặt chữ vào ô như người gõ ----------
    function datGiaTri(e, v) {
        Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set.call(e, v);
        var k = w.jQuery && w.jQuery(e).data("kendoAutoComplete"); if (k) k.value(v);
        e.dispatchEvent(new Event("input", { bubbles: true }));
    }
    function phatEnter(e) {
        ["keydown", "keypress", "keyup"].forEach(function (loai) {
            var ev = new KeyboardEvent(loai, { key: "Enter", code: "Enter", bubbles: true, cancelable: true });
            try { Object.defineProperty(ev, "keyCode", { get: function () { return 13; } }); Object.defineProperty(ev, "which", { get: function () { return 13; } }); } catch (x) { }
            e.dispatchEvent(ev);
        });
        e.dispatchEvent(new Event("change", { bubbles: true }));
    }

    // ---------- nói ----------
    function dungNoi() {
        if (nghe) { var n = nghe; nghe = null; try { n.stop(); } catch (e) { } }
        if (nutNoi) { nutNoi.classList.remove("dang"); nutNoi.innerHTML = "<i class='fas fa-microphone' aria-hidden='true'></i><span>Nói</span>"; }
    }
    function bao(m) { if (w.toastr) w.toastr.warning(m); else console.warn(m); }
    function batNoi() {
        if (!coNoi() || !o) return;
        if (nghe) { dungNoi(); return; }
        var dich = o, xong = "";
        try {
            nghe = new SR(); nghe.lang = "vi-VN"; nghe.interimResults = true; nghe.continuous = false; nghe.maxAlternatives = 1;
            nghe.onresult = function (e) {
                var t = "", f = "";
                for (var i = 0; i < e.results.length; i++) { if (e.results[i].isFinal) f += e.results[i][0].transcript; else t += e.results[i][0].transcript; }
                xong = (f || t).replace(/\s+/g, " ").replace(/[.。]$/, "").trim();
                datGiaTri(dich, xong);
            };
            nghe.onerror = function (e) {
                var n = nghe; dungNoi(); if (!n) return;
                if (e.error === "not-allowed" || e.error === "service-not-allowed") bao("Chưa cho phép dùng micro — bật quyền micro cho trang này rồi thử lại.");
                else if (e.error !== "no-speech" && e.error !== "aborted") bao("Không nghe được (" + e.error + ") — thử lại hoặc gõ vào ô.");
            };
            nghe.onend = function () {
                var coNghe = !!nghe; dungNoi();
                if (!coNghe || !xong) return;
                try { dich.focus(); } catch (x) { }
                // bảng lệnh Ctrl+K: Enter là chọn mục đầu → không tự Enter, câu dài thì tìm bằng AI luôn
                if (dich.classList.contains("sbk-pl__o")) { if (xong.split(" ").length >= 4 && w.SBKhung && w.SBKhung.timAI) w.SBKhung.timAI(xong); return; }
                phatEnter(dich);
            };
            nghe.start();
            nutNoi.classList.add("dang"); nutNoi.innerHTML = "<i class='fas fa-stop' aria-hidden='true'></i><span>Đang nghe…</span>";
        } catch (e) { dungNoi(); bao("Không mở được micro — gõ vào ô tìm."); }
    }

    // ---------- tìm bằng AI ----------
    function timAI() {
        var q = o ? String(o.value || "").trim() : "";
        if (w.SBKhung && w.SBKhung.timAI) { w.SBKhung.timAI(q); return; }
        if (w.SBAi) { w.SBAi.open(); if (q) w.SBAi.ask(q); }
    }

    d.addEventListener("focusin", function (e) { if (laOTim(e.target)) hien(e.target); }, true);
    d.addEventListener("focusout", function (e) { if (e.target === o) giauSau(); }, true);
    w.addEventListener("scroll", function () { if (o) datCho(); }, true);
    w.addEventListener("resize", function () { if (o) datCho(); });
    d.addEventListener("keydown", function (e) {
        if (!e.altKey || e.ctrlKey || e.metaKey || !o || d.activeElement !== o) return;
        if (e.code === "KeyM") { e.preventDefault(); batNoi(); }
        else if (e.code === "KeyI" && laOChung(o)) { e.preventDefault(); timAI(); }
    }, true);

    w.SBGiongNoi = { coNoi: coNoi, laOTim: laOTim, laOChung: laOChung };
})(window, document);

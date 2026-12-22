/* ===== SmartBee – Hộp hỏi AI (gắn đầu body mọi trang) ===== */
(function (w, d) {
    "use strict";
    var mounted = false, bodyEl, panel, maskEl;

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>]/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" })[c]; }); }
    // câu trả lời cho phép thẻ b/i/br đơn giản -> giữ nguyên các thẻ an toàn
    // 15/12/2026 (bảo mật): khử TOÀN BỘ HTML rồi chỉ khôi phục đúng thẻ trần <b> <i> <br> <strong> <em> — bản cũ giữ nguyên thuộc tính (vd <b onmouseover=…>) nên chạy được mã
    function safeHtml(s) { return esc(s).replace(/&lt;(\/?(?:b|i|br|strong|em))\s*\/?&gt;/gi, "<$1>"); }

    function el(tag, cls, html) { var e = d.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; }

    function build() {
        if (mounted) return; mounted = true;
        // Thanh hỏi ở đầu trang
        var bar = el("div"); bar.id = "sbAiBar";
        // 03/12/2026: [+] đầu thanh · chế độ Tìm kiếm | AI Mode (sb-timchung.js điều khiển) · ô nhập · nút đi. «Hướng dẫn» + «Bản tin» chuyển xuống footer.
        bar.innerHTML = "<button type='button' class='sbai-btn sbai-plus' id='sbAiAttach' title='Thêm: đính kèm file để tạo việc' aria-label='Thêm tệp đính kèm'><i class='fas fa-plus'></i></button>" +
            "<input id='sbAiQuick' placeholder='Tìm kiếm…' autocomplete='off'/>" +
            "<span class='sbai-mode' role='radiogroup' aria-label='Chế độ của thanh'>" +   /* 03/12: chế độ bên PHẢI, bỏ nút mũi tên (Enter để thực hiện) */
                "<button type='button' class='sbai-mbtn' data-sbmode='tim' role='radio' aria-checked='true' title='Tìm kiếm trong trang / chức năng (phím /)'><i class='fas fa-search'></i><span>Tìm</span></button>" +
                "<button type='button' class='sbai-mbtn' data-sbmode='ai' role='radio' aria-checked='false' title='AI Mode — hỏi trợ lý (Ctrl/⌘+K đổi chế độ)'><i class='fas fa-magic'></i><span>AI</span></button></span>" +
            "<input type='file' id='sbAiFile' style='display:none' accept='.txt,.csv,.md,.xlsx,.docx,.pdf,.png,.jpg'/>";
        // Gắn TRONG #idpagebodywrapper (content, ngoài vùng cuộn section.content) để không bị header che.
        // 03/12/2026: mặc định ẨN; icon kính lúp bên phải header bấm để hiện/ẩn (không có header → luôn hiện như trước).
        var mount = d.getElementById("idpagebodywrapper") || d.body;
        mount.insertBefore(bar, mount.firstChild);
        var phai = d.querySelector(".main-header .navbar-nav.sb-right, .main-header .navbar-nav.ml-auto");
        if (phai) ganHeader(bar, phai);
        // «Hướng dẫn» (F1, số tài liệu của trang) → footer, thay nút cũ chỉ mở trang tài liệu; không có footer thì để ẩn (F1 vẫn dùng được)
        var help = el("button", "sbf-btn sbf-help"); help.type = "button"; help.id = "sbHelpBtn"; help.title = "Hướng dẫn sử dụng trang này (F1)"; help.setAttribute("aria-label", "Hướng dẫn sử dụng");
        help.innerHTML = "<i class='fas fa-book-open'></i><em id='sbHelpCnt' class='sbf-dem'></em>";
        var fc = d.querySelector("footer.main-footer .section-footer-center");
        if (fc) { var cu = fc.querySelector("button[onclick*='HuongDan']"); if (cu) cu.parentNode.replaceChild(help, cu); else fc.appendChild(help); }
        else { help.hidden = true; d.body.appendChild(help); }

        maskEl = el("div", "sbai-mask"); d.body.appendChild(maskEl);
        panel = el("div"); panel.id = "sbAiPanel";
        panel.innerHTML =
            "<div class='sbai-head'><i class='fas fa-robot fa-lg'></i><div><b>Trợ lý SmartBee</b><small id='sbAiCon'>Chỉ xem, theo quyền</small></div>" +
                "<button type='button' class='sbai-moi' id='sbAiMoi' title='Cuộc trò chuyện mới' aria-label='Cuộc trò chuyện mới'><i class='fas fa-redo-alt' aria-hidden='true'></i></button>" +
                "<button type='button' class='sbai-x' id='sbAiClose' title='Đóng (Esc)' aria-label='Đóng'>&times;</button></div>" +
            "<div class='sbai-body' id='sbAiBody'></div>" +
            "<div class='sbai-sug' id='sbAiSug'></div>" +
            "<div class='sbai-foot'><input id='sbAiInput' placeholder='Nhập câu hỏi…' aria-label='Câu hỏi' maxlength='1000' autocomplete='off'/><button type='button' id='sbAiSend' aria-label='Gửi'><i class='fas fa-paper-plane'></i></button></div>";
        d.body.appendChild(panel);
        bodyEl = d.getElementById("sbAiBody");

        var nutDi = d.getElementById("sbAiOpen"); if (nutDi) nutDi.addEventListener("click", function () { var v = d.getElementById("sbAiQuick").value.trim(); open(); if (v) ask(v); });
        d.getElementById("sbAiQuick").addEventListener("keydown", function (e) { if (e.key === "Enter") { var v = this.value.trim(); open(); if (v) ask(v); } });
        d.getElementById("sbAiAttach").addEventListener("click", function () { d.getElementById("sbAiFile").click(); });
        d.getElementById("sbAiFile").addEventListener("change", function () {
            var f = this.files && this.files[0]; if (!f) { return; }
            open();
            var title = f.name.replace(/\.[^.]+$/, "");
            addMsg("me", "<i class='fas fa-paperclip'></i> " + esc(f.name));
            if (/\.(txt|csv|md)$/i.test(f.name)) {
                var rd = new FileReader();
                rd.onload = function () { proposeTask(title, String(rd.result || "").slice(0, 1500)); };
                rd.readAsText(f);
            } else { proposeTask(title, "Tạo từ tệp đính kèm: " + f.name); }
            this.value = "";
        });
        d.getElementById("sbAiClose").addEventListener("click", close);
        maskEl.addEventListener("click", close);
        d.getElementById("sbAiMoi").addEventListener("click", hoiMoi);
        d.getElementById("sbAiSend").addEventListener("click", function () { if (dangHoi) { dangHoi.abort(); return; } var i = d.getElementById("sbAiInput"); if (i.value.trim()) ask(i.value.trim()); });
        d.getElementById("sbAiInput").addEventListener("keydown", function (e) { if (e.key === "Enter" && this.value.trim()) ask(this.value.trim()); });

        moNho();
        H.init();
    }

    /* ---- 03/12/2026: thanh Tìm/AI giữ vị trí cũ (đầu nội dung), mặc định ẨN; icon kính lúp trên header bấm hiện/ẩn ---- */
    function ganHeader(bar, phai) {
        var li = el("li", "nav-item sb-tim-item"); li.id = "sbTimItem";
        var nut = el("button", "sb-tim-nut", "<i class='fas fa-search' aria-hidden='true'></i><span class='sb-tim-chu'>Tìm chức năng, dự án, người…</span><kbd class='sb-tim-phim' aria-hidden='true'>/</kbd>");   // 07/12 (lượt 3): máy tính hiện thành ô tìm dài dễ bấm (sb-khung.css mục 11), điện thoại vẫn chỉ icon   // 07/12 (lượt 2): chỉ icon, tròn nổi bật (ô «gõ lệnh» đã ẩn, Ctrl/⌘+K vẫn mở bảng lệnh)
        nut.type = "button"; nut.id = "sbTimNut"; nut.title = "Tìm kiếm / Hỏi AI (phím /)"; nut.setAttribute("aria-label", "Tìm kiếm");
        nut.setAttribute("aria-label", "Hiện thanh tìm kiếm"); nut.setAttribute("aria-expanded", "false"); nut.setAttribute("aria-controls", "sbAiBar");
        li.appendChild(nut); phai.insertBefore(li, phai.firstChild);
        d.documentElement.classList.add("sb-tim-icon");   // có icon → thanh được phép thu
        var inp = bar.querySelector("#sbAiQuick");
        // nút × xoá nhanh từ khoá (phát 'input' để trang bỏ lọc như khi xoá tay)
        var xoa = el("button", "sbai-btn sb-tim-xoa", "<i class='fas fa-times' aria-hidden='true'></i>");
        xoa.type = "button"; xoa.title = "Xoá từ khoá"; xoa.setAttribute("aria-label", "Xoá từ khoá"); xoa.hidden = true;
        inp.parentNode.insertBefore(xoa, inp.nextSibling);
        function capXoa() { xoa.hidden = !inp.value; nut.classList.toggle("is-co", !!inp.value.trim()); }
        inp.addEventListener("input", capXoa);
        xoa.addEventListener("mousedown", function (e) { e.preventDefault(); });
        xoa.addEventListener("click", function () { inp.value = ""; inp.dispatchEvent(new Event("input", { bubbles: true })); capXoa(); inp.focus(); });
        setInterval(function () { if ((!inp.value) !== xoa.hidden) capXoa(); }, 800);   // giá trị đổi bằng code (sb-timchung lấy từ ô của trang)
        function mo(tapTrung) {
            d.documentElement.classList.add("sb-tim-mo"); nut.setAttribute("aria-expanded", "true"); nut.setAttribute("aria-label", "Ẩn thanh tìm kiếm");
            if (tapTrung !== false) setTimeout(function () { inp.focus(); inp.select(); }, 0);
        }
        function thu() {
            if (inp.value.trim()) return;   // còn chữ → giữ hiện
            d.documentElement.classList.remove("sb-tim-mo"); nut.setAttribute("aria-expanded", "false"); nut.setAttribute("aria-label", "Hiện thanh tìm kiếm");
            capXoa();   // đang lọc theo từ khoá → chấm báo trên icon
            if (d.activeElement === inp) inp.blur();
        }
        function dangMo() { return d.documentElement.classList.contains("sb-tim-mo"); }
        // NGUYÊN TẮC (03/12): ô có chữ → thanh LUÔN hiện + GIỮ nội dung (bấm icon chỉ đưa con trỏ vào ô; muốn ẩn thì xoá chữ bằng ×)
        nut.addEventListener("click", function () { if (inp.value.trim()) { mo(); return; } dangMo() ? thu() : mo(); });
        // 07/12/2026 (chủ dự án): rời trang là XOÁ nội dung ô Tìm/AI — trang mới hay quay lại trang cũ đều bắt đầu với ô trống
        // (bỏ cách nhớ theo từng trang bằng sessionStorage 03/12; dọn khoá cũ «sbTim:*» còn sót trong phiên)
        try { for (var n = sessionStorage.length - 1; n >= 0; n--) { var kk = sessionStorage.key(n); if (kk && kk.indexOf("sbTim:") === 0) sessionStorage.removeItem(kk); } } catch (e) { }
        inp.setAttribute("autocomplete", "off");   // trình duyệt không tự điền lại chữ cũ khi bấm Quay lại
        inp.addEventListener("input", function () { if (inp.value.trim() && !dangMo()) mo(false); });
        w.addEventListener("pageshow", function (e) {   // trang lấy lại từ bộ nhớ đệm (nút Quay lại) → xoá chữ + bỏ lọc như bấm ×
            if (!e.persisted || !inp.value) return;
            inp.value = ""; inp.dispatchEvent(new Event("input", { bubbles: true })); capXoa(); thu();
        });
        // Esc khi ô trống → ẩn; bấm ra ngoài khi ô trống → ẩn (đang có từ khoá thì giữ thanh để thấy điều kiện lọc)
        inp.addEventListener("keydown", function (e) { if (e.key === "Escape" && !inp.value.trim()) { thu(); nut.focus(); } });
        d.addEventListener("mousedown", function (e) {
            if (!dangMo() || inp.value.trim()) return;
            var t = e.target; if (li.contains(t) || bar.contains(t) || (t.closest && t.closest(".sbtc-ds, #sbAiPanel, .sbai-mask"))) return;
            thu();
        }, true);
        // phím «/» và Ctrl/⌘+K hiện thanh trước (sb-timchung.js xử lý tiếp: chọn chế độ + đưa con trỏ vào ô)
        d.addEventListener("keydown", function (e) {
            if (dangMo() || d.documentElement.classList.contains("sb-embed")) return;
            var t = e.target, go = t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName));
            if ((e.key === "/" && !go) || ((e.ctrlKey || e.metaKey) && (e.key === "k" || e.key === "K"))) mo(false);
        }, true);
        w.SBTimHeader = { mo: mo, thu: thu, dangMo: dangMo };
    }

    function open() { maskEl.classList.add("show"); panel.classList.add("show"); d.body.classList.add("sb-troly-mo"); bodyEl.scrollTop = bodyEl.scrollHeight; setTimeout(function () { var i = d.getElementById("sbAiInput"); if (i) i.focus(); }, 50); }
    function close() {
        var dangMo = panel.classList.contains("show");
        maskEl.classList.remove("show"); panel.classList.remove("show"); d.body.classList.remove("sb-troly-mo");
        // 05/12/2026: đóng trợ lý → con trỏ về lại thanh (đang hiện) để gõ tiếp ngay
        var q = d.getElementById("sbAiQuick");
        if (dangMo && q && (!w.SBTimHeader || w.SBTimHeader.dangMo())) setTimeout(function () { try { q.focus({ preventScroll: true }); } catch (e) { } }, 0);
    }
    // 05/12/2026: Esc đóng khung trợ lý AI (như mọi popup)
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && panel && panel.classList.contains("show")) { e.preventDefault(); close(); } });

    function addMsg(role, html) {
        var m = el("div", "sbai-msg " + (role === "me" ? "me" : "ai"));
        var av = el("div", "sbai-av", role === "me" ? "<i class='fas fa-user'></i>" : "<i class='fas fa-robot'></i>");
        var b = el("div", "sbai-bubble", html);
        m.appendChild(av); m.appendChild(b); bodyEl.appendChild(m);
        bodyEl.scrollTop = bodyEl.scrollHeight; return b;
    }
    function setSug(list) {
        var s = d.getElementById("sbAiSug"); s.innerHTML = "";
        (list || []).forEach(function (q) { var btn = el("button", null, esc(q)); btn.addEventListener("click", function () { ask(q); }); s.appendChild(btn); });
    }
    function greet() {
        addMsg("ai", "Xin chào! Hỏi mình về <b>điểm, chấm công, công việc</b> của bạn, <b>dự án</b> bạn được xem, hoặc <b>cách làm</b> trong phần mềm.");
        setSug(["Tháng này tôi thiếu công ngày nào?", "Việc nào của tôi quá hạn?", "Điểm KPI của tôi thế nào?", "Hướng dẫn trang này"]);
    }

    function ask(q) {
        if (dangHoi) { if (w.showWarningNotify) showWarningNotify("Câu trước đang được trả lời — bấm ■ để dừng."); return; }
        d.getElementById("sbAiInput").value = "";
        // 05/12: chế độ Tìm (hỏi AI bằng Shift+Enter / mục «Hỏi AI») → GIỮ chữ trên thanh vì trang vẫn đang lọc theo chữ đó
        if (!w.SBTimChung || w.SBTimChung.cheDo() !== "tim") d.getElementById("sbAiQuick").value = "";
        addMsg("me", esc(q));
        // "hướng dẫn trang này" -> mở ngăn hướng dẫn của trang hiện tại
        if (/^(xem |mo |mở )?(huong dan|hướng dẫn)( (trang|man hinh|màn hình) (nay|này))?\??$/i.test(q.trim())) {
            // 07/12/2026: màn có «chỉ dẫn trên màn» → mở bảng chọn chỉ dẫn (tô sáng từng bước); không có → tài liệu như cũ
            if (w.SBChiDan) {
                w.SBChiDan.dsTrang().then(function (ds) {
                    if (ds.filter(function (x) { return x.trang.indexOf("*") < 0; }).length) { addMsg("ai", "Mình mở <b>chỉ dẫn trên màn</b> cho trang này — chọn việc cần làm, mình chỉ từng bước."); close(); w.SBChiDan.moChon(); }
                    else { addMsg("ai", "Mình mở <b>tài liệu hướng dẫn</b> của trang này ở bên phải."); close(); H.open(); }
                });
                return;
            }
            addMsg("ai", "Mình mở <b>tài liệu hướng dẫn</b> của trang này ở bên phải.");
            close(); H.open(); return;
        }
        // 07/12/2026 — «Hướng dẫn tương tác trực tiếp trên màn hình» (sb-chidan.js):
        //  · «Tạo giúp… / Tìm giúp…» → kiểm quyền hiệu lực; thiếu quyền thì từ chối + nêu quyền cần; đủ quyền thì mở form điền sẵn, chỉ ghi khi người dùng bấm Lưu.
        //  · «Làm sao / Cách…» khớp chỉ dẫn CÓ THẬT (người dùng có quyền) → trả lời ≤ 3 dòng + gọi start_ui_guide (tô sáng từng bước).
        //  · Không khớp → luồng cũ (tài liệu hướng dẫn + trợ lý dữ liệu). Không bịa tên nút: chỉ dẫn chỉ trỏ phần tử đang có trên màn.
        if (w.SBChiDan && !ask._quaCd) {
            var CD = w.SBChiDan;
            if (CD.laThaoTac(q)) {
                CD.thaoTac(q, function (html) { var m = addMsg("ai", html); bindDocLinks(m); bodyEl.scrollTop = bodyEl.scrollHeight; return m; })
                    .then(xuLyKqCd);
                return;
            }
            if (CD.laHoiCach(q)) {
                CD.timTheoCauHoi(q).then(function (k) {
                    if (!k) {
                        // 07/12: không khớp từ khoá → hỏi trợ lý AI máy chủ (Claude Haiku 5.5) chọn chỉ dẫn theo nghĩa; BE chưa bật / lỗi → luồng cũ
                        var cho = addMsg("ai", "<span class='sbai-typing'>Đang tìm chỉ dẫn <i class='fas fa-circle fa-2xs'></i><i class='fas fa-circle fa-2xs'></i><i class='fas fa-circle fa-2xs'></i></span>"), daGhi = false;
                        var ghi = function (html) { var m = cho; if (daGhi) m = addMsg("ai", html); else { cho.innerHTML = html; daGhi = true; } bindDocLinks(m); bodyEl.scrollTop = bodyEl.scrollHeight; return m; };
                        H.search(q, 3).then(function (docs) { return CD.hoiAI(q, ghi, docs); }).then(function (kq) {
                            if (kq) return xuLyKqCd(kq);
                            cho.remove();
                            ask._quaCd = true; try { d.getElementById("sbAiBody").lastChild.remove(); ask(q); } finally { ask._quaCd = false; }
                        });
                        return;
                    }
                    if (k.khongQuyen) { addMsg("ai", CD.tuChoiHtml(k)); return; }
                    addMsg("ai", CD.traLoiHtml(k.cd));
                    setSug(["Hướng dẫn trang này", "Làm quen giao diện"]);
                    setTimeout(function () { close(); CD.start_ui_guide(k.cd.ma); }, 700);
                });
                return;
            }
        }
        hoiDap(q);
    }

    /* ===== 15/12/2026 — HỎI ĐÁP THEO QUYỀN, chữ chạy dần (POST /Home/TroLyHoiDap → BE trolyai-hoidap, SSE) =====
       BE lo danh tính, quyền, hạn mức. Sự kiện: congcu {Ten} · chu {T} · xoachu · the {TieuDe, So, Cot, Dong, Nut, Ghi} · loi {Ma, Chu} · xong {Con}.
       Chữ của AI: Markdown đã thoát HTML, rồi bỏ mọi link / ảnh / thuộc tính (aiMd). Link chỉ có ở nút trong thẻ, do BE tạo.
       Không gọi được AI → bài hướng dẫn liên quan + nút tìm trong phần mềm. Chữ (không gồm thẻ số liệu) nhớ trong tab 30 phút để sang màn khác hỏi tiếp. */
    var dangHoi = null, NHO = "sbTroLy:", HAN_NHO = 30 * 60000, nho = null;
    function nguoiNho() { return String(d.documentElement.getAttribute("data-sb-user") || "").toLowerCase(); }
    function luuNho() { nho.luc = Date.now(); try { sessionStorage.setItem(NHO, JSON.stringify(nho)); } catch (e) { } }
    function phienMoi() { nho = { nguoi: nguoiNho(), phien: Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 10), tin: [] }; }
    function moNho() {
        try { nho = JSON.parse(sessionStorage.getItem(NHO) || "null"); } catch (e) { nho = null; }
        if (!nho || nho.nguoi !== nguoiNho() || Date.now() - nho.luc > HAN_NHO) { try { sessionStorage.removeItem(NHO); } catch (e) { } phienMoi(); greet(); return; }
        nho.tin.forEach(function (t) { if (t.q) addMsg("me", esc(t.q)); if (t.a) addMsg("ai", "").appendChild(aiMd(t.a)); });
        setSug([]);
    }
    function hoiMoi() {
        if (dangHoi) dangHoi.abort();
        try { sessionStorage.removeItem(NHO); } catch (e) { }
        bodyEl.innerHTML = ""; phienMoi(); greet(); var i = d.getElementById("sbAiInput"); if (i) i.focus();
    }
    var THE_DUOC = /^(P|B|STRONG|I|EM|BR|UL|OL|LI|CODE|PRE|H[2-6]|HR|BLOCKQUOTE|DIV|TABLE|THEAD|TBODY|TR|TH|TD)$/;
    function aiMd(s) {
        var hop = el("div", "sbai-md"), t = d.createElement("template");
        t.innerHTML = H.md(String(s).replace(/```[^\n]*/g, "```").replace(/!?\[([^\[\]]*)\]\([^)]*\)/g, "$1"));   // template: không chạy mã, không tải tài nguyên
        Array.prototype.slice.call(t.content.querySelectorAll("*")).forEach(function (e) {
            if (!THE_DUOC.test(e.tagName)) { e.replaceWith(d.createTextNode(e.textContent)); return; }
            var bang = e.tagName === "DIV"; while (e.attributes.length) e.removeAttribute(e.attributes[0].name); if (bang) e.className = "sbh-tbl";
        });
        hop.appendChild(t.content); return hop;
    }
    function theSo(x) {
        var h = "<b class='sbai-the__ten'>" + esc(x.TieuDe) + "</b>";
        if ((x.So || []).length) h += "<div class='sbai-the__so'>" + x.So.map(function (o) { return "<div" + (o.Muc === "do" || o.Muc === "cam" ? " class='is-" + o.Muc + "'" : "") + "><span>" + esc(o.Nhan) + "</span><b>" + esc(o.Gia) + "</b></div>"; }).join("") + "</div>";
        if ((x.Dong || []).length) h += "<div class='sbh-tbl'><table><thead><tr>" + x.Cot.map(function (c) { return "<th>" + esc(c) + "</th>"; }).join("") + "</tr></thead><tbody>" +
            x.Dong.map(function (g) { return "<tr>" + g.map(function (c) { return "<td>" + esc(c) + "</td>"; }).join("") + "</tr>"; }).join("") + "</tbody></table></div>";
        if (x.Ghi) h += "<small class='sbai-the__ghi'>" + esc(x.Ghi) + "</small>";
        var nut = (x.Nut || []).filter(function (n) { return /^\/[A-Za-z]/.test(n.Url); });   // chỉ đường dẫn nội bộ; không có quyền màn thì sbAnKhongQuyen (site.js) tự ẩn
        if (nut.length) h += "<div class='sbai-the__nut'>" + nut.map(function (n) { return "<a class='btn btn-light border' href='" + esc(n.Url) + "'>" + esc(n.Chu) + "</a>"; }).join("") + "</div>";
        return el("div", "sbai-the", h);
    }
    function nutGui(dang) {
        var b = d.getElementById("sbAiSend"); b.innerHTML = "<i class='fas fa-" + (dang ? "stop" : "paper-plane") + "' aria-hidden='true'></i>";
        b.title = dang ? "Dừng trả lời" : "Gửi"; b.setAttribute("aria-label", b.title);
    }
    function hoiDap(q) {
        var bong = addMsg("ai", ""), dong = el("div", "sbai-typing"), khungChu = el("div"), khungThe = el("div", "sbai-cacthe"), chu = "", xong = false, loi = null, hen = 0, dm = new AbortController();
        bong.setAttribute("aria-live", "polite"); bong.appendChild(dong); bong.appendChild(khungChu); bong.appendChild(khungThe);
        function cho(t) { dong.hidden = !t; dong.innerHTML = t ? esc(t) + " <i class='fas fa-circle fa-2xs'></i><i class='fas fa-circle fa-2xs'></i><i class='fas fa-circle fa-2xs'></i>" : ""; }
        function cuon() { if (bodyEl.scrollHeight - bodyEl.scrollTop - bodyEl.clientHeight < 160) bodyEl.scrollTop = bodyEl.scrollHeight; }   // đang đọc phía trên thì không kéo xuống
        function ve() { hen = 0; khungChu.innerHTML = ""; if (chu) khungChu.appendChild(aiMd(chu)); cuon(); }
        function nhan(ten, x) {
            if (ten === "chu") { cho(""); chu += x.T; if (!hen) hen = w.setTimeout(ve, 60); }
            else if (ten === "xoachu") { chu = ""; ve(); cho("Đang xử lý"); }
            else if (ten === "congcu") cho(x.Ten);
            else if (ten === "the") { khungThe.appendChild(theSo(x)); cho("Đang viết trả lời"); cuon(); }
            else if (ten === "loi") loi = x;
            else if (ten === "xong") { xong = true; if (x.Con != null && x.Con <= 5) d.getElementById("sbAiCon").textContent = "Còn " + x.Con + " câu hôm nay"; }
        }
        dangHoi = dm; nutGui(true); setSug([]); cho("Đang suy nghĩ");
        fetch("/Home/TroLyHoiDap", { method: "POST", credentials: "same-origin", signal: dm.signal, headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" },
            body: JSON.stringify({ Cau: q, Phien: nho.phien, Trang: String(d.title || "").slice(0, 80) + " (" + location.pathname + ")" }) })
            .then(function (r) {
                if (!r.ok || !r.body || !/event-stream/.test(r.headers.get("Content-Type") || "")) throw new Error("khong-luong");
                var doc = r.body.getReader(), gm = new TextDecoder(), dem = "";
                return (function tiep() {
                    return doc.read().then(function (k) {
                        dem += gm.decode(k.value || new Uint8Array(), { stream: !k.done });
                        var v; while ((v = dem.indexOf("\n\n")) >= 0) {
                            var m = /^event: (\w+)\ndata: ([\s\S]*)$/.exec(dem.slice(0, v)); dem = dem.slice(v + 2);
                            if (m) nhan(m[1], JSON.parse(m[2]));
                        }
                        return k.done ? null : tiep();
                    });
                })();
            })
            .catch(function (e) { if (!loi) loi = e && e.name === "AbortError" ? { Ma: "DUNG" } : { Ma: "BAN", Chu: "Trợ lý AI đang bận." }; })
            .then(function () {
                w.clearTimeout(hen); ve(); cho(""); dangHoi = null; nutGui(false);
                if (!loi && !xong) loi = { Ma: "BAN", Chu: "Trợ lý AI đang bận." };
                if (loi && loi.Ma === "DUNG") khungChu.appendChild(el("p", "sbai-ghi", "Đã dừng."));
                else if (loi && (chu || khungThe.childNodes.length)) khungChu.appendChild(el("p", "sbai-ghi", "Trả lời bị ngắt giữa chừng. " + esc(loi.Chu || "")));
                else if (loi && loi.Ma === "DANG_HOI") khungChu.appendChild(el("p", "sbai-ghi", esc(loi.Chu)));
                else if (loi) traTaiLieu(q, khungChu, loi.Chu);
                if (chu) { nho.tin.push({ q: q, a: chu }); nho.tin = nho.tin.slice(-12); luuNho(); }
                cuon();
            });
    }
    // không dùng được AI → trả lời theo tài liệu hướng dẫn + nút tìm trong phần mềm (Ctrl+K)
    function traTaiLieu(q, khung, chu) {
        H.search(q, 3).then(null, function () { return []; }).then(function (docs) {
            khung.innerHTML = (chu ? "<p class='sbai-ghi'>" + esc(chu) + "</p>" : "") + (docs.length ? docAnswer(docs) : "Mình chưa tìm thấy tài liệu phù hợp. <a href='/Home/HuongDan'>Xem toàn bộ tài liệu hướng dẫn</a>.") +
                (w.SBKhung && w.SBKhung.moLenh ? "<div class='sbai-the__nut'><button type='button' class='btn btn-light border' data-tim><i class='fas fa-search' aria-hidden='true'></i> Tìm trong phần mềm</button></div>" : "");
            bindDocLinks(khung); var n = khung.querySelector("[data-tim]"); if (n) n.addEventListener("click", function () { close(); w.SBKhung.moLenh(q); });
            bodyEl.scrollTop = bodyEl.scrollHeight;
        });
    }
    // kết quả thao tác / trợ lý AI của sb-chidan: "dong" → đóng khung; {chay: ma} → đóng khung rồi tô sáng từng bước
    function xuLyKqCd(kq) {
        if (kq === "dong") { close(); return; }
        if (kq && kq.chay && w.SBChiDan) { setSug(["Hướng dẫn trang này", "Làm quen giao diện"]); setTimeout(function () { close(); w.SBChiDan.start_ui_guide(kq.chay); }, 900); }
    }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function docAnswer(docs) {
        var a = docs[0];
        var html = "Theo tài liệu <b>" + esc(a.TieuDe) + "</b>:<div class='sbai-doc'>" + esc(a.Doan) + "</div>";
        return html + docRefs(docs);
    }
    function docRefs(docs) {
        return "<div class='sbai-docref'><small><i class='fas fa-book-open'></i> Tài liệu hướng dẫn liên quan</small><div class='sbai-links'>" +
            docs.map(function (x) { return "<a href='javascript:void(0)' data-sbdoc='" + esc(x.Ma) + "'>" + esc(x.TieuDe) + "</a>"; }).join("") + "</div></div>";
    }
    function bindDocLinks(root) {
        Array.prototype.forEach.call(root.querySelectorAll("[data-sbdoc]"), function (a) {
            a.addEventListener("click", function () { close(); H.open(a.getAttribute("data-sbdoc")); });
        });
    }

    // ===== Yêu cầu TẠO MỚI (công việc điền sẵn / mở form tạo của bất kỳ chức năng) =====
    function proposeTask(ten, moTa, url) {
        var b = addMsg("ai", "Mình đã chuẩn bị <b>tạo công việc</b>: <b>" + esc(ten) + "</b>.");
        var wrap = el("div", "sbai-links", "<a href='javascript:void(0)' class='sbaiMk'><i class='fas fa-plus'></i> Mở form tạo việc đã điền</a>");
        b.appendChild(wrap);
        wrap.querySelector(".sbaiMk").addEventListener("click", function () {
            try { sessionStorage.setItem("sb_cv_prefill", JSON.stringify({ ten: ten, moTa: moTa || "" })); } catch (e) { }
            w.location.href = url || "/QuanLyCongViec/Index";
        });
    }

    // ===== Tài liệu hướng dẫn sử dụng (ngăn bên phải; nút "Hướng dẫn", phím F1, mọi phần tử [data-sb-help="mã"]) =====
    var H = (function () {
        var API = "/Home/";
        var drawer, mask, listEl, viewEl, searchEl, pageDocs = [], allDocs = null, inited = false;

        // 30/11/2026: danh sách hướng dẫn ít đổi → nhớ 10 phút trong phiên trình duyệt, chuyển trang không gọi lại
        function getJson(url) {
            if (/HuongDanDanhSach/i.test(url)) {
                var kn = "sbNho.hd." + url, x = null; try { x = JSON.parse(sessionStorage.getItem(kn) || "null"); } catch (e) { }
                if (x && Date.now() - x.l < 600000) return Promise.resolve(x.d);
                return getJsonGoc(url).then(function (d) { try { sessionStorage.setItem(kn, JSON.stringify({ l: Date.now(), d: d })); } catch (e) { } return d; });
            }
            return getJsonGoc(url);
        }
        function getJsonGoc(url) {
            return fetch(url, { credentials: "same-origin", headers: { "X-Requested-With": "XMLHttpRequest" } })
                .then(function (r) {
                    // hết phiên -> máy chủ chuyển về trang đăng nhập (HTML), không phải JSON
                    if (!r.ok || !/json/i.test(r.headers.get("content-type") || "")) throw new Error("phien");
                    return r.json();
                });
        }
        var MSG_PHIEN = "Phiên đăng nhập đã hết — vui lòng tải lại trang và đăng nhập lại.";

        // --- Markdown tối giản, AN TOÀN (thoát HTML trước, chỉ sinh thẻ đã biết) ---
        function inline(raw) {
            // đoạn `code` giữ nguyên chữ, không xử lý liên kết/định dạng bên trong
            var parts = String(raw).split(/(`[^`]+`)/);
            if (parts.length > 1) return parts.map(function (p, k) { return k % 2 ? "<code>" + esc(p.slice(1, -1)) + "</code>" : inline(p); }).join("");
            var s = esc(raw).replace(/'/g, "&#39;").replace(/"/g, "&quot;");
            s = s.replace(/!\[([^\]]*)\]\(((?:https?:\/\/|\/)[^\s)]+)\)/g, "<img src='$2' alt='$1' loading='lazy'/>");
            s = s.replace(/\[([^\]]+)\]\(((?:https?:\/\/|\/|#)[^\s)]*)\)/g, function (m, t, u) {
                var ext = /^https?:/.test(u); return "<a href='" + u + "'" + (ext ? " target='_blank' rel='noopener'" : "") + ">" + t + "</a>";
            });
            s = s.replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>").replace(/(^|[^*])\*([^*\s][^*]*)\*/g, "$1<i>$2</i>");
            s = s.replace(/\[\[([a-z0-9-]+)\]\]/g, "<a href='javascript:void(0)' data-sbdoc='$1'>$1</a>"); // liên kết sang tài liệu khác
            return s;
        }
        function md(src) {
            var lines = String(src || "").replace(/\r\n/g, "\n").split("\n"), out = [], i = 0, m;
            function para(buf) { if (buf.length) out.push("<p>" + inline(buf.join(" ")) + "</p>"); }
            var buf = [];
            while (i < lines.length) {
                var ln = lines[i];
                if (/^```/.test(ln)) {
                    para(buf); buf = []; var code = []; i++;
                    var loaiKhoi = ln.replace(/^```/, "").trim();
                    while (i < lines.length && !/^```/.test(lines[i])) code.push(lines[i++]);
                    if (loaiKhoi === "sb-chidan") {   // 07/12/2026: khối chỉ dẫn trên màn (sb-chidan.js) → nút chạy, không in JSON
                        try { var cdx = JSON.parse(code.join("\n")); (Array.isArray(cdx) ? cdx : [cdx]).forEach(function (c) { if (c && c.ma) out.push("<p><a href='javascript:void(0)' class='btn btn-light border' data-sbcd='" + esc(c.ma) + "'><i class='fas fa-hand-pointer'></i> Chỉ trên màn: " + esc(c.tieuDe || c.ma) + "</a></p>"); }); }
                        catch (e) { out.push("<p><i>Khối chỉ dẫn trên màn bị lỗi JSON — sửa lại tài liệu.</i></p>"); }
                        i++; continue;
                    }
                    out.push("<pre><code>" + esc(code.join("\n")) + "</code></pre>"); i++; continue;
                }
                if ((m = /^(#{1,4})\s+(.*)$/.exec(ln))) { para(buf); buf = []; var lv = m[1].length + 1; out.push("<h" + lv + ">" + inline(m[2]) + "</h" + lv + ">"); i++; continue; }
                if (/^\s*(---|\*\*\*)\s*$/.test(ln)) { para(buf); buf = []; out.push("<hr/>"); i++; continue; }
                if (/^>\s?/.test(ln)) {
                    para(buf); buf = []; var q = [];
                    while (i < lines.length && /^>\s?/.test(lines[i])) q.push(lines[i++].replace(/^>\s?/, ""));
                    out.push("<blockquote>" + md(q.join("\n")) + "</blockquote>"); continue;
                }
                if (/^\|.*\|\s*$/.test(ln)) {
                    para(buf); buf = []; var rows = [];
                    while (i < lines.length && /^\|.*\|\s*$/.test(lines[i])) rows.push(lines[i++]);
                    var cells = function (r) { return r.trim().replace(/^\||\|$/g, "").split("|").map(function (c) { return c.trim(); }); };
                    var t = "<div class='sbh-tbl'><table><thead><tr>" + cells(rows[0]).map(function (c) { return "<th>" + inline(c) + "</th>"; }).join("") + "</tr></thead><tbody>";
                    rows.slice(/^\|[\s:|-]+\|$/.test(rows[1] || "") ? 2 : 1).forEach(function (r) { t += "<tr>" + cells(r).map(function (c) { return "<td>" + inline(c) + "</td>"; }).join("") + "</tr>"; });
                    out.push(t + "</tbody></table></div>"); continue;
                }
                if ((m = /^(\s*)([-*+]|\d+[.)])\s+/.exec(ln))) {
                    para(buf); buf = []; var ordered = /\d/.test(m[2]), items = [];
                    while (i < lines.length && (m = /^(\s*)([-*+]|\d+[.)])\s+(.*)$/.exec(lines[i]))) {
                        var it = { t: m[3], sub: [] }; i++;
                        while (i < lines.length && /^\s{2,}\S/.test(lines[i])) it.sub.push(lines[i++].replace(/^\s{2,4}/, ""));
                        items.push(it);
                    }
                    var tag = ordered ? "ol" : "ul";
                    out.push("<" + tag + ">" + items.map(function (x) { return "<li>" + inline(x.t) + (x.sub.length ? md(x.sub.join("\n")) : "") + "</li>"; }).join("") + "</" + tag + ">");
                    continue;
                }
                if (/^\s*$/.test(ln)) { para(buf); buf = []; i++; continue; }
                buf.push(ln.trim()); i++;
            }
            para(buf);
            return out.join("");
        }

        function build() {
            if (drawer) return;
            mask = el("div", "sbh-mask"); d.body.appendChild(mask);
            drawer = el("aside"); drawer.id = "sbHelpDrawer"; drawer.setAttribute("aria-label", "Hướng dẫn sử dụng");
            drawer.innerHTML =
                "<div class='sbh-head'><i class='fas fa-book-open'></i><div><b>Hướng dẫn sử dụng</b><small id='sbhSub'>Tài liệu cho trang đang mở</small></div>" +
                "<a class='sbh-ic' href='/Home/HuongDan' title='Mở trang quản lý tài liệu'><i class='fas fa-external-link-alt'></i></a>" +
                "<button class='sbh-ic' id='sbhClose' title='Đóng'>&times;</button></div>" +
                "<div class='sbh-search'><i class='fas fa-search'></i><input id='sbhQ' placeholder='Tìm trong tài liệu (không cần dấu)…' autocomplete='off'/></div>" +
                "<div class='sbh-list' id='sbhList'></div><div class='sbh-view' id='sbhView'></div>";
            d.body.appendChild(drawer);
            listEl = d.getElementById("sbhList"); viewEl = d.getElementById("sbhView"); searchEl = d.getElementById("sbhQ");
            d.getElementById("sbhClose").addEventListener("click", hide);
            mask.addEventListener("click", hide);
            var tm; searchEl.addEventListener("input", function () { clearTimeout(tm); var v = this.value.trim(); tm = setTimeout(function () { v ? doSearch(v) : showList(); }, 250); });
            drawer.addEventListener("click", function (e) { var a = e.target.closest("[data-sbdoc]"); if (a) { e.preventDefault(); openDoc(a.getAttribute("data-sbdoc")); } });
        }
        function show() { build(); mask.classList.add("show"); drawer.classList.add("show"); }
        function hide() { if (!drawer) return; mask.classList.remove("show"); drawer.classList.remove("show"); }

        function item(x) {
            return "<a href='javascript:void(0)' class='sbh-item' data-sbdoc='" + esc(x.Ma) + "'><i class='fas fa-file-alt'></i><span><b>" + esc(x.TieuDe) + "</b>" +
                (x.MoTa || x.Doan ? "<small>" + esc(x.Doan || x.MoTa) + "</small>" : "") + "</span></a>";
        }
        function showList() {
            viewEl.style.display = "none"; listEl.style.display = "";
            var html = "<div id='sbhChiDan'></div>";   // 07/12/2026: «Chỉ dẫn trên màn» (sb-chidan.js) của trang — điền sau khi đọc quyền
            if (pageDocs.length) html += "<div class='sbh-cap'>Cho trang này</div>" + pageDocs.map(item).join("");
            else html += "<div class='sbh-empty'>Trang này chưa có tài liệu riêng. Xem các tài liệu chung bên dưới, hoặc tìm theo từ khóa.</div>";
            listEl.innerHTML = html + "<div class='sbh-cap'>Tất cả tài liệu</div><div id='sbhAll'><div class='sbh-empty'>Đang tải…</div></div>";
            if (w.SBChiDan) w.SBChiDan.dsTrang().then(function (ds) {
                var box = d.getElementById("sbhChiDan"); if (!box || !ds.length) return;
                box.innerHTML = "<div class='sbh-cap'>Chỉ dẫn trên màn</div>" + ds.map(function (x) {
                    return "<a href='javascript:void(0)' class='sbh-item' data-sbcd='" + esc(x.ma) + "'><i class='fas fa-hand-pointer'></i><span><b>" + esc(x.tieuDe) + "</b>" +
                        (x.moTa ? "<small>" + esc(x.moTa) + "</small>" : "") + "</span></a>";
                }).join("");
            });
            loadAll().then(function (all) {
                var box = d.getElementById("sbhAll"); if (!box || !all) return;
                var groups = {};
                all.forEach(function (x) { (groups[x.Nhom || "Chung"] = groups[x.Nhom || "Chung"] || []).push(x); });
                box.innerHTML = Object.keys(groups).map(function (g) { return "<div class='sbh-grp'>" + esc(g) + "</div>" + groups[g].map(item).join(""); }).join("") ||
                    "<div class='sbh-empty'>Chưa có tài liệu nào.</div>";
            });
        }
        function loadAll() {
            if (allDocs) return Promise.resolve(allDocs);
            return getJson(API + "HuongDanDanhSach").then(function (r) { allDocs = (r && r.Data) || []; return allDocs; })
                .catch(function () { var b = d.getElementById("sbhAll"); if (b) b.innerHTML = "<div class='sbh-empty'>" + MSG_PHIEN + "</div>"; return null; });
        }
        function searchRaw(q, top) {
            return getJson(API + "HuongDanTimKiem?top=" + (top || 5) + "&q=" + encodeURIComponent(q) + "&trang=" + encodeURIComponent(location.pathname))
                .then(function (r) { return (r && r.Status && r.Data) || []; });
        }
        function search(q, top) { return searchRaw(q, top).catch(function () { return []; }); }
        function doSearch(q) {
            viewEl.style.display = "none"; listEl.style.display = "";
            listEl.innerHTML = "<div class='sbh-empty'>Đang tìm…</div>";
            searchRaw(q, 8).catch(function () { listEl.innerHTML = "<div class='sbh-empty'>" + MSG_PHIEN + "</div>"; return null; }).then(function (ds) {
                if (!ds) return;
                listEl.innerHTML = ds.length ? "<div class='sbh-cap'>Kết quả cho “" + esc(q) + "”</div>" + ds.map(item).join("")
                    : "<div class='sbh-empty'>Không tìm thấy tài liệu cho “" + esc(q) + "”. <a href='javascript:void(0)' id='sbhAskAi'>Hỏi trợ lý AI</a></div>";
                var a = d.getElementById("sbhAskAi"); if (a) a.addEventListener("click", function () { hide(); if (w.SBAi) { w.SBAi.open(); w.SBAi.ask(q); } });
            });
        }
        function openDoc(ma) {
            show(); listEl.style.display = "none"; viewEl.style.display = "";
            viewEl.innerHTML = "<div class='sbh-empty'>Đang mở…</div>";
            getJson(API + "HuongDanChiTiet?ma=" + encodeURIComponent(ma)).then(function (r) {
                if (!r || !r.Status) { viewEl.innerHTML = "<div class='sbh-empty'>" + esc((r && r.Message) || "Không mở được tài liệu.") + "</div>"; return; }
                var t = r.Data;
                viewEl.innerHTML =
                    "<div class='sbh-bar'><button class='sbh-back' id='sbhBack'><i class='fas fa-arrow-left'></i> Danh sách</button>" +
                    "<a href='/Home/HuongDan?ma=" + encodeURIComponent(t.Ma) + "'><i class='fas fa-expand'></i> Toàn trang</a>" +
                    (r.DuocSua ? "<a href='/Home/HuongDan?ma=" + encodeURIComponent(t.Ma) + "&sua=1'><i class='fas fa-pen'></i> Sửa</a>" : "") + "</div>" +
                    "<h1 class='sbh-title'>" + esc(t.TieuDe) + "</h1>" +
                    "<div class='sbh-meta'>" + (t.PhienBan ? "<b>" + esc(t.PhienBan) + "</b> · " : "") + (t.Nhom ? esc(t.Nhom) + " · " : "") + (t.CapNhat ? "Cập nhật " + esc(t.CapNhat) : "") + "</div>" +
                    "<div class='sbh-md'>" + md(t.NoiDung) + "</div>";
                d.getElementById("sbhBack").addEventListener("click", function () { searchEl.value ? doSearch(searchEl.value.trim()) : showList(); });
                viewEl.scrollTop = 0;
            }).catch(function () { viewEl.innerHTML = "<div class='sbh-empty'>" + MSG_PHIEN + "</div>"; });
        }
        function open(ma) {
            show();
            if (ma) openDoc(ma);
            else if (pageDocs.length === 1) openDoc(pageDocs[0].Ma);
            else showList();
        }

        // Gắn "?" cạnh tiêu đề trang khi trang có tài liệu riêng
        // Mỗi màn hình đặt tiêu đề một kiểu -> lấy phần tử tiêu đề HIỆN đầu tiên trong vùng nội dung (bỏ thanh trên, menu, popup)
        var TITLE_SEL = ".header-title, .content-header h1, section.content h1, .page-title, [class*='topbar__title'], [class*='page-head'] h1, .card-header .card-title";
        function findTitle() {
            var ds = d.querySelectorAll(TITLE_SEL);
            for (var i = 0; i < ds.length; i++) {
                var e = ds[i];
                if (e.offsetParent === null || e.closest("header, nav, .main-header, .main-sidebar, .modal, .k-window, #sbHelpDrawer, #sbAiPanel")) continue;
                return e;
            }
            return null;
        }
        function markTitle() {
            if (!pageDocs.length || d.querySelector(".sbh-q")) return;
            var h = findTitle();
            if (!h) return;
            var a = el("a", "sbh-q", "<i class='far fa-question-circle'></i>");
            a.href = "javascript:void(0)"; a.title = "Hướng dẫn sử dụng trang này";
            a.addEventListener("click", function () { open(); });
            h.appendChild(a);
        }

        function init() {
            if (inited) return; inited = true;
            var btn = d.getElementById("sbHelpBtn");
            if (btn) btn.addEventListener("click", function () { open(); });
            d.addEventListener("keydown", function (e) {
                if (e.key === "F1") { e.preventDefault(); drawer && drawer.classList.contains("show") ? hide() : open(); }
                else if (e.key === "Escape") hide();
            });
            // Phần tử bất kỳ trong trang: <a data-sb-help="bang-luong">?</a> -> mở đúng tài liệu
            d.addEventListener("click", function (e) {
                var a = e.target.closest && e.target.closest("[data-sb-help]");
                if (a) { e.preventDefault(); open(a.getAttribute("data-sb-help")); }
            });
            getJson(API + "HuongDanDanhSach?trang=" + encodeURIComponent(location.pathname)).then(function (r) {
                // Tài liệu gắn "*" (mọi trang) đã có trong "Tất cả tài liệu" -> chỉ đếm tài liệu gắn đúng trang này
                pageDocs = ((r && r.Data) || []).filter(function (x) { return !(x.ViTri || []).every(function (v) { return v === "*"; }); });
                var c = d.getElementById("sbHelpCnt"); if (c) c.textContent = pageDocs.length ? pageDocs.length : "";
                markTitle(); setTimeout(markTitle, 900); setTimeout(markTitle, 2500); // trang vẽ chậm (Kendo, tải sau)
            }).catch(function () { });
        }

        return { init: init, open: open, hide: hide, search: search, md: md };
    })();
    w.SBHelp = H;

    if (d.readyState !== "loading") build();
    else d.addEventListener("DOMContentLoaded", build);
    w.SBAi = { open: open, ask: ask };
})(window, document);

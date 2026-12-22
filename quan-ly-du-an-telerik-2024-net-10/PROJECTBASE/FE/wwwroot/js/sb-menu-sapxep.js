/* sb-menu-sapxep.js (06/12/2026) — /Menu › tab «Bố cục menu»
   Sắp xếp menu trái trên dữ liệu SẴN CÓ: nhóm gốc / nhóm con = /NhomQuyen (tên, icon, thứ tự, nhóm cha), mục = /Menu (tên, nhóm, thứ tự, hiện trên menu).
   Ai thấy mục nào vẫn do /VaiTro (quyền Xem). Menu cũ và menu mới (sb-khung.js) cùng đọc nguồn này.
   API: POST /Menu/BoCucApi/{doc|luu} (quyền trang Menu). Kéo thả mục giữa các nhóm (hoặc ↑ ↓ bằng bàn phím), ↑ ↓ đổi thứ tự nhóm.
   Lưu: chỉ gửi bản ghi có thay đổi; mọi người thấy menu mới ở lần mở trang tiếp. Màu theo biến theme-*. */
(function ($) {
    if (window.SBMenuSapXep) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var chuan = function (s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); };
    function api(id, d) { return $.ajax({ url: "/Menu/BoCucApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }); }
    function iconLop(html) { var m = String(html || "").match(/\bfa-(?!fw\b|lg\b)[a-z0-9-]+/); return m ? m[0] : ""; }
    function css() {
        if (document.getElementById("sbMsxCss")) return;
        var s = document.createElement("style"); s.id = "sbMsxCss";
        s.textContent =
            ".msx{display:flex;flex-direction:column;gap:10px;margin:0 0 26px}" +
            ".msx-thanh{display:flex;flex-wrap:wrap;gap:10px;align-items:center;background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:10px;padding:10px}" +
            ".msx-thanh input[type=search]{flex:1 1 240px;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 12px}" +
            ".msx-thanh label{margin:0;display:inline-flex;gap:6px;align-items:center;font-size:13px;color:var(--text-color,#4c5768);white-space:nowrap}" +
            ".msx-dem{font-size:13px;color:var(--font-color,#6b7686);white-space:nowrap}.msx-dem b{color:var(--primary-color,#3166b3)}" +
            ".msx-nut{height:41px;min-width:max-content;padding:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-weight:600;cursor:pointer}" +
            ".msx-nut i{color:var(--primary-color,#3166b3);margin-right:6px}.msx-nut:disabled{opacity:.5;cursor:default}" +
            ".msx-luu{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff}.msx-luu i{color:#fff}" +
            ".msx-ghi{font-size:13px;color:var(--font-color,#6b7686);margin:0;line-height:1.5}" +
            ".msx-luoi{display:grid;grid-template-columns:repeat(auto-fill,minmax(320px,1fr));gap:10px;align-items:start}" +
            ".msx-nhom{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:10px;overflow:hidden}" +
            ".msx-nhom.doi{box-shadow:inset 3px 0 0 var(--primary-color,#3166b3)}" +
            ".msx-dau{display:grid;grid-template-columns:34px 1fr auto;gap:8px;align-items:center;padding:8px 10px;background:var(--bg-color,#f7f9fd);border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".msx-ic{width:34px;height:34px;display:flex;align-items:center;justify-content:center;color:var(--primary-color,#3166b3);font-size:16px}" +
            ".msx-ten{height:36px;border:1px solid transparent;border-radius:8px;padding:0 8px;font-weight:700;background:transparent;color:var(--text-title-color,#35445c);min-width:0;width:100%}" +
            ".msx-ten:hover,.msx-ten:focus{border-color:var(--border-color,#e2e7ee);background:var(--color-white,#fff)}" +
            ".msx-dk{display:flex;gap:4px}.msx-dk button{width:32px;height:32px;border:0;border-radius:8px;background:transparent;color:var(--font-color,#6b7686);cursor:pointer}.msx-dk button:hover{background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#3166b3)}" +
            ".msx-phu{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".msx-phu label{margin:0;font-size:12px;color:var(--font-color,#6b7686);display:flex;flex-direction:column;gap:3px;min-width:0}" +
            ".msx-phu input,.msx-phu select{height:36px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px;font-size:13px;min-width:0;width:100%}" +
            ".msx-ds{list-style:none;margin:0;padding:6px;min-height:46px}.msx-ds.keo{background:var(--primary-color-soft,#eef3fb)}" +
            ".msx-con{border-top:1px dashed var(--border-color,#e2e7ee)}.msx-con-dau{padding:6px 12px 0;font-size:12px;font-weight:700;color:var(--font-color,#6b7686);text-transform:uppercase;letter-spacing:.3px}" +
            ".msx-muc{display:grid;grid-template-columns:20px minmax(0,1fr) 34px;gap:6px;align-items:center;padding:4px 6px;border-radius:8px;cursor:grab}" +
            ".msx-muc:hover{background:var(--bg-color,#f7f9fd)}.msx-muc.dang-keo{opacity:.4}.msx-muc.doi .msx-mten{box-shadow:inset 2px 0 0 var(--primary-color,#3166b3)}" +
            ".msx-muc.an .msx-mten{color:var(--font-color,#9aa3af);text-decoration:line-through}" +
            ".msx-keo{color:var(--font-color,#9aa3af);text-align:center}" +
            ".msx-mten{height:30px;border:1px solid transparent;border-radius:6px;padding:0 6px;background:transparent;font-size:13px;color:var(--text-color,#4c5768);min-width:0;width:100%}" +
            ".msx-mten:hover,.msx-mten:focus{border-color:var(--border-color,#e2e7ee);background:var(--color-white,#fff)}" +
            ".msx-mgiua{display:flex;flex-direction:column;min-width:0}.msx-ma{font-size:11px;line-height:14px;padding:0 7px 2px;color:var(--font-color,#9aa3af);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
            ".msx-hien{width:34px;height:34px;border:0;border-radius:8px;background:transparent;color:var(--primary-color,#3166b3);cursor:pointer}.msx-muc.an .msx-hien{color:var(--font-color,#9aa3af)}" +
            ".msx-trong{padding:10px;text-align:center;font-size:12px;color:var(--font-color,#9aa3af)}" +
            ".msx-loc .msx-muc:not(.khop){display:none}" +
            "@media (max-width:767.98px){.msx-luoi{grid-template-columns:1fr}.msx-thanh{display:grid;grid-template-columns:1fr 1fr}.msx-thanh input[type=search],.msx-ghi{grid-column:1/-1}.msx-nut{width:100%}}";
        document.head.appendChild(s);
    }

    function mount(el) {
        css();
        var $r = $(el), D = null, GOC = {}, sua = false;
        $r.html("<div class='msx'><div class='msx-trong'>Đang tải…</div></div>");
        function nap() {
            api("doc").then(function (d) {
                sua = !!d.Sua;
                D = { nhom: (d.Nhom || []).map(function (n) { return { Id: String(n.Id).toLowerCase(), TenGoi: (n.TenGoi || "").trim(), Icon: n.Icon || "", Sort: n.Sort, ParentId: n.ParentId ? String(n.ParentId).toLowerCase() : "" }; }),
                      menu: (d.Menu || []).map(function (m) { return { ControllerName: m.ControllerName, Controller: m.Controller, Action: m.Action, TenGoi: (m.TenGoi || "").trim(), NhomQuyenId: String(m.NhomQuyenId || "").toLowerCase(), Sort: m.Sort, IsShowMenu: !!m.IsShowMenu }; }) };
                D.nhom.sort(function (a, b) { return (a.Sort || 0) - (b.Sort || 0); });
                D.menu.sort(function (a, b) { return (a.Sort || 0) - (b.Sort || 0) || a.TenGoi.localeCompare(b.TenGoi); });
                GOC = { nhom: {}, menu: {} };
                D.nhom.forEach(function (n) { GOC.nhom[n.Id] = JSON.stringify([n.TenGoi, n.Icon, n.Sort, n.ParentId]); });
                D.menu.forEach(function (m) { GOC.menu[m.ControllerName] = JSON.stringify([m.TenGoi, m.NhomQuyenId, m.Sort, m.IsShowMenu]); });
                ve();
            }, function (m) { $r.html("<div class='msx'><div class='msx-trong'>" + E(m) + "</div></div>"); });
        }
        function goc() { return D.nhom.filter(function (n) { return !n.ParentId || !D.nhom.some(function (x) { return x.Id === n.ParentId; }); }); }
        function con(id) { return D.nhom.filter(function (n) { return n.ParentId === id; }); }
        function mucCua(id) { return D.menu.filter(function (m) { return m.NhomQuyenId === id; }); }
        function veMuc(m) {
            var ma = (m.Controller || "") + ((m.Action || "index").toLowerCase() === "index" ? "" : "/" + m.Action);
            return "<li class='msx-muc" + (m.IsShowMenu ? "" : " an") + "' draggable='" + sua + "' data-m='" + E(m.ControllerName) + "' data-tim='" + E(chuan(m.TenGoi + " " + ma)) + "'>" +
                "<i class='fas fa-grip-vertical msx-keo' aria-hidden='true'></i>" +
                "<span class='msx-mgiua'><input class='msx-mten' value='" + E(m.TenGoi) + "' aria-label='Tên mục' " + (sua ? "" : "readonly") + " title='" + E(m.TenGoi) + "'>" +
                "<span class='msx-ma' title='/" + E(ma) + "'>/" + E(ma) + "</span></span>" +
                "<button type='button' class='msx-hien' " + (sua ? "" : "disabled") + " title='" + (m.IsShowMenu ? "Đang hiện trên menu — bấm để ẩn" : "Đang ẩn khỏi menu — bấm để hiện") + "' aria-label='Ẩn / hiện trên menu'><i class='fas " + (m.IsShowMenu ? "fa-eye" : "fa-eye-slash") + "'></i></button></li>";
        }
        function veDs(id) { var l = mucCua(id); return "<ul class='msx-ds' data-n='" + id + "'>" + (l.length ? l.map(veMuc).join("") : "<li class='msx-trong'>Kéo mục vào đây</li>") + "</ul>"; }
        function ve() {
            var dsGoc = goc(), opt = function (n) { return "<option value=''>— Gốc (phân hệ) —</option>" + dsGoc.filter(function (x) { return x.Id !== n.Id; }).map(function (x) { return "<option value='" + x.Id + "'" + (n.ParentId === x.Id ? " selected" : "") + ">" + E(x.TenGoi) + "</option>"; }).join(""); };
            var dsKhong = D.menu.filter(function (m) { return !D.nhom.some(function (n) { return n.Id === m.NhomQuyenId; }); });
            $r.html("<div class='msx'>" +
                "<div class='msx-thanh'><input type='search' class='msx-tim' placeholder='Tìm mục menu…' aria-label='Tìm mục menu'>" +
                "<label><input type='checkbox' class='msx-chian'> Chỉ mục đang ẩn</label><span class='msx-dem'></span>" +
                "<button type='button' class='msx-nut msx-lai'><i class='fas fa-undo'></i>Hoàn tác</button>" +
                (sua ? "<button type='button' class='msx-nut msx-luu'><i class='fas fa-save'></i>Lưu bố cục</button>" : "") +
                "<p class='msx-ghi'>Nhóm gốc = phân hệ trên menu (khai báo ở <a href='/NhomQuyen'>Nhóm quyền</a>), nhóm con = nhãn trong phân hệ; mục = màn hình (<a href='/Menu'>Menu</a>). " +
                "Kéo ⋮⋮ để chuyển mục sang nhóm khác / đổi thứ tự (bàn phím: chọn ô tên rồi Alt + ↑ ↓), 👁 ẩn / hiện trên menu. Ai thấy mục nào vẫn theo <a href='/VaiTro'>Vai trò và phân quyền</a>. " +
                "Lưu xong mọi người thấy menu mới ở lần mở trang tiếp.</p></div>" +
                "<div class='msx-luoi'>" + dsGoc.map(function (n, i) {
                    return "<section class='msx-nhom' data-g='" + n.Id + "'><div class='msx-dau'><span class='msx-ic'><i class='fas " + E(iconLop(n.Icon) || "fa-folder") + "'></i></span>" +
                        "<input class='msx-ten' data-f='TenGoi' value='" + E(n.TenGoi) + "' aria-label='Tên nhóm' " + (sua ? "" : "readonly") + ">" +
                        "<span class='msx-dk'>" + (sua ? "<button type='button' data-di='-1' title='Lên trên' aria-label='Đưa nhóm lên'" + (i ? "" : " disabled") + "><i class='fas fa-arrow-up'></i></button><button type='button' data-di='1' title='Xuống dưới' aria-label='Đưa nhóm xuống'" + (i < dsGoc.length - 1 ? "" : " disabled") + "><i class='fas fa-arrow-down'></i></button>" : "") + "</span></div>" +
                        "<div class='msx-phu'><label>Icon (Font Awesome)<input data-f='Icon' value='" + E(iconLop(n.Icon)) + "' placeholder='vd fa-users' " + (sua ? "" : "readonly") + "></label><label>Nhóm cha<select data-f='ParentId' " + (sua ? "" : "disabled") + ">" + opt(n) + "</select></label></div>" +
                        veDs(n.Id) +
                        con(n.Id).map(function (c) {
                            return "<div class='msx-con' data-g='" + c.Id + "'><div class='msx-dau'><span class='msx-ic'><i class='fas fa-level-up-alt fa-rotate-90'></i></span><input class='msx-ten' data-f='TenGoi' value='" + E(c.TenGoi) + "' aria-label='Tên nhóm con' " + (sua ? "" : "readonly") + ">" +
                                "<span class='msx-dk'>" + (sua ? "<select data-f='ParentId' aria-label='Nhóm cha' style='height:32px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;max-width:130px'>" + opt(c) + "</select>" : "") + "</span></div>" + veDs(c.Id) + "</div>";
                        }).join("") + "</section>";
                }).join("") +
                (dsKhong.length ? "<section class='msx-nhom'><div class='msx-dau'><span class='msx-ic'><i class='fas fa-question'></i></span><b>Chưa có nhóm (" + dsKhong.length + ")</b><span></span></div><ul class='msx-ds' data-n=''>" + dsKhong.map(veMuc).join("") + "</ul></section>" : "") +
                "</div></div>");
            dem();
        }
        // thay đổi so với bản gốc
        function doiDs() {
            var n = [], m = [];
            D.nhom.forEach(function (x) { if (JSON.stringify([x.TenGoi, x.Icon, x.Sort, x.ParentId]) !== GOC.nhom[x.Id]) n.push(x); });
            D.menu.forEach(function (x) { if (JSON.stringify([x.TenGoi, x.NhomQuyenId, x.Sort, x.IsShowMenu]) !== GOC.menu[x.ControllerName]) m.push(x); });
            return { n: n, m: m };
        }
        function dem() {
            var c = doiDs(), t = c.n.length + c.m.length;
            $r.find(".msx-dem").html(t ? "<b>" + t + "</b> thay đổi chưa lưu" : "Chưa thay đổi");
            $r.find(".msx-luu,.msx-lai").prop("disabled", !t);
            $r.find(".msx-nhom,.msx-con").each(function () { var g = this.getAttribute("data-g"); $(this).toggleClass("doi", c.n.some(function (x) { return x.Id === g; })); });
            $r.find(".msx-muc").each(function () { var k = this.getAttribute("data-m"); $(this).toggleClass("doi", c.m.some(function (x) { return x.ControllerName === k; })); });
        }
        function tim(k) { return D.menu.filter(function (m) { return m.ControllerName === k; })[0]; }
        function nhom(id) { return D.nhom.filter(function (n) { return n.Id === id; })[0]; }
        // đọc lại thứ tự từ DOM: mục theo danh sách chứa nó; Sort = (vị trí + 1) × 10 chỉ khi thứ tự danh sách đổi
        function docThuTu() {
            $r.find(".msx-ds").each(function () {
                var gid = this.getAttribute("data-n"), ks = $(this).children(".msx-muc").map(function () { return this.getAttribute("data-m"); }).get();
                ks.forEach(function (k) { var m = tim(k); if (m && gid) m.NhomQuyenId = gid; });
                var cu = D.menu.filter(function (m) { return m.NhomQuyenId === gid && ks.indexOf(m.ControllerName) >= 0; }).sort(function (a, b) { return (a.Sort || 0) - (b.Sort || 0); }).map(function (m) { return m.ControllerName; });
                if (cu.join("|") !== ks.join("|")) ks.forEach(function (k, i) { tim(k).Sort = (i + 1) * 10; });
                $(this).children(".msx-trong").toggle(!ks.length);
            });
            dem();
        }
        // kéo thả
        var keo = null;
        $r.on("dragstart", ".msx-muc", function (e) { if (!sua) return; keo = this; this.classList.add("dang-keo"); try { e.originalEvent.dataTransfer.setData("text/plain", this.getAttribute("data-m")); e.originalEvent.dataTransfer.effectAllowed = "move"; } catch (x) { } });
        $r.on("dragend", ".msx-muc", function () { this.classList.remove("dang-keo"); $r.find(".msx-ds").removeClass("keo"); keo = null; docThuTu(); });
        $r.on("dragover", ".msx-ds", function (e) {
            if (!keo) return; e.preventDefault(); $r.find(".msx-ds").not(this).removeClass("keo"); this.classList.add("keo");
            var y = e.originalEvent.clientY, sau = null;
            $(this).children(".msx-muc").not(keo).each(function () { var b = this.getBoundingClientRect(); if (y < b.top + b.height / 2) { sau = this; return false; } });
            if (sau) this.insertBefore(keo, sau); else this.appendChild(keo);
        });
        $r.on("drop", ".msx-ds", function (e) { e.preventDefault(); });
        // bàn phím: Alt + ↑ ↓ trong ô tên mục
        $r.on("keydown", ".msx-mten", function (e) {
            if (!sua || !e.altKey || (e.key !== "ArrowUp" && e.key !== "ArrowDown")) return;
            e.preventDefault(); var li = this.closest(".msx-muc");
            if (e.key === "ArrowUp" && li.previousElementSibling && li.previousElementSibling.classList.contains("msx-muc")) li.parentNode.insertBefore(li, li.previousElementSibling);
            else if (e.key === "ArrowDown" && li.nextElementSibling) li.parentNode.insertBefore(li.nextElementSibling, li);
            docThuTu(); this.focus();
        });
        $r.on("input", ".msx-mten", function () { var m = tim(this.closest(".msx-muc").getAttribute("data-m")); if (m) { m.TenGoi = this.value.trim() || m.TenGoi; dem(); } });
        $r.on("click", ".msx-hien", function () {
            var li = this.closest(".msx-muc"), m = tim(li.getAttribute("data-m")); if (!m) return;
            m.IsShowMenu = !m.IsShowMenu; li.classList.toggle("an", !m.IsShowMenu);
            this.innerHTML = "<i class='fas " + (m.IsShowMenu ? "fa-eye" : "fa-eye-slash") + "'></i>"; this.title = m.IsShowMenu ? "Đang hiện trên menu — bấm để ẩn" : "Đang ẩn khỏi menu — bấm để hiện"; dem();
        });
        $r.on("input change", "[data-f]", function () {
            var n = nhom(this.closest("[data-g]").getAttribute("data-g")); if (!n) return;
            var f = this.getAttribute("data-f"), v = this.value.trim();
            if (f === "TenGoi") n.TenGoi = v || n.TenGoi;
            else if (f === "Icon") { var lop = (v.match(/fa-[a-z0-9-]+/) || [""])[0]; n.Icon = lop ? "<i class=\"fas " + lop + " nav-icon\"></i>" : n.Icon; $(this).closest(".msx-nhom").find("> .msx-dau .msx-ic i").attr("class", "fas " + (lop || "fa-folder")); }
            else if (f === "ParentId" && this.tagName === "SELECT" && (this.value || "") !== n.ParentId) { n.ParentId = this.value || ""; if (!n.ParentId) n.Sort = (Math.max.apply(null, goc().map(function (x) { return x.Sort || 0; })) || 0) + 10; ve(); return; }
            dem();
        });
        $r.on("click", "[data-di]", function () {
            var g = goc(), id = this.closest(".msx-nhom").getAttribute("data-g"), i = g.map(function (x) { return x.Id; }).indexOf(id), j = i + Number(this.getAttribute("data-di"));
            if (i < 0 || j < 0 || j >= g.length) return;
            var t = g[i]; g[i] = g[j]; g[j] = t; g.forEach(function (x, k) { x.Sort = (k + 1) * 10; });
            D.nhom.sort(function (a, b) { return (a.Sort || 0) - (b.Sort || 0); }); ve();
        });
        $r.on("input", ".msx-tim", loc); $r.on("change", ".msx-chian", loc);
        function loc() {
            var q = chuan($r.find(".msx-tim").val()), chiAn = $r.find(".msx-chian").prop("checked");
            $r.find(".msx").toggleClass("msx-loc", !!q || chiAn);
            $r.find(".msx-muc").each(function () { $(this).toggleClass("khop", (!q || this.getAttribute("data-tim").indexOf(q) >= 0) && (!chiAn || this.classList.contains("an"))); });
        }
        $r.on("click", ".msx-lai", function () { if (confirm("Bỏ mọi thay đổi chưa lưu?")) nap(); });
        $r.on("click", ".msx-luu", function () {
            var c = doiDs(); if (!c.n.length && !c.m.length) return;
            var $b = $(this).prop("disabled", true);
            api("luu", {
                Nhom: c.n.map(function (x) { return { Id: x.Id, TenGoi: x.TenGoi, Icon: x.Icon, Sort: x.Sort, ParentId: x.ParentId || null }; }),
                Menu: c.m.map(function (x) { return { ControllerName: x.ControllerName, TenGoi: x.TenGoi, NhomQuyenId: x.NhomQuyenId, Sort: x.Sort, IsShowMenu: x.IsShowMenu }; })
            }).then(function (d) {
                if (window.showSuccessNotify) showSuccessNotify("Đã lưu bố cục menu: " + d.SoNhom + " nhóm, " + d.SoMenu + " mục. Mở lại trang để thấy menu mới.");
                nap();
            }, function (m) { if (window.showErrorNotify) showErrorNotify(m); else alert(m); nap(); }).always(function () { $b.prop("disabled", false); });
        });
        $(window).on("beforeunload.msx", function () { if (D && (function (c) { return c.n.length + c.m.length; })(doiDs())) return "Còn thay đổi chưa lưu."; });
        nap();
        return { hien: function () { } };
    }
    window.SBMenuSapXep = { mount: mount };
})(jQuery);

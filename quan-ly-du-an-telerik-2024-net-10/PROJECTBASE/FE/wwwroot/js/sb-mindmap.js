/* ===== SmartBee Mindmap engine (vanilla, pan/scroll/zoom, action node) =====
 * SBMindmap.create(container, opts)
 *   opts: {
 *     title, subtitle, editable:bool, toolbar:[{key,label,icon,primary}],
 *     data: node,  // node = {id,title,sub?,icon?,color?,amount?,badge?,work?,url?,meta?,children:[]}
 *     actionsFor(node) -> [{key,label,icon,cls}],   // menu hành động khi bấm node
 *     onAction(action, node, api),                  // xử lý hành động
 *     onToolbar(key, api)
 *   }
 * Trả về api: {refresh, setData, fit, destroy, el, openModal, closeModal, escape}
 */
(function (w) {
    "use strict";
    var XGAP = 234, YGAP = 54, PAD = 60;

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]; }); }
    function money(n) { n = Number(n) || 0; return n.toLocaleString("vi-VN"); }

    // Bố cục TOẢ TRÒN (mind map truyền thống): tâm ở giữa, nhánh toả ra theo góc.
    var RING = 176;
    function layout(root) {
        var nodes = [], edges = [];
        function countLeaves(n) {
            var kids = (!n._collapsed && n.children && n.children.length) ? n.children : null;
            if (!kids) { n._leaves = 1; return 1; }
            var s = 0; kids.forEach(function (c) { s += countLeaves(c); }); n._leaves = Math.max(1, s); return n._leaves;
        }
        countLeaves(root);
        function place(n, depth, a0, a1, parent) {
            var ang = (a0 + a1) / 2, r = depth ? depth * RING + 70 : 0;   // +70: chừa chỗ cho nút gốc (tên dự án dài) không đè vòng 1
            n._x = Math.cos(ang) * r; n._y = Math.sin(ang) * r; n._depth = depth; n._ang = ang; n._parent = parent;
            nodes.push(n);
            var kids = (!n._collapsed && n.children && n.children.length) ? n.children : null;
            if (kids) {
                var span = (depth === 0) ? Math.PI * 2 : Math.min(a1 - a0, Math.PI * 0.92);
                var start = (depth === 0) ? -Math.PI / 2 : ang - span / 2, cur = start;
                // Góc tối thiểu cho mỗi nhánh (đủ chỗ cho nhãn ở vòng kế tiếp) — tránh các nhánh ít lá dồn vào một góc và đè nhau
                var minAng = Math.min(span / kids.length, 200 / ((depth + 1) * RING));
                var goc = kids.map(function (c) { return Math.max(minAng, span * c._leaves / n._leaves); });
                var du = goc.reduce(function (a, x) { return a + x; }, 0) - span;
                if (du > 0) { var co = goc.reduce(function (a, x) { return a + (x > minAng ? x - minAng : 0); }, 0) || 1; goc = goc.map(function (x) { return x > minAng ? x - du * (x - minAng) / co : x; }); }
                kids.forEach(function (c, i) {
                    var ca0 = cur, ca1 = cur + goc[i]; cur = ca1;
                    edges.push([n, c]); place(c, depth + 1, ca0, ca1, n);
                });
            }
        }
        place(root, 0, 0, Math.PI * 2, null);
        var minX = 1e9, minY = 1e9, maxX = -1e9, maxY = -1e9;
        nodes.forEach(function (n) { minX = Math.min(minX, n._x); minY = Math.min(minY, n._y); maxX = Math.max(maxX, n._x); maxY = Math.max(maxY, n._y); });
        var pad = 150;
        nodes.forEach(function (n) { n._x = n._x - minX + pad; n._y = n._y - minY + pad; });
        return { nodes: nodes, edges: edges, w: (maxX - minX) + pad * 2, h: (maxY - minY) + pad * 2 };
    }

    // 01/12/2026: Bố cục NGANG (cây trái → phải, kiểu XMind / MindManager): tên dài vẫn đọc được, nhánh không bao giờ chồng nhau.
    // Toạ độ: _x = mép TRÁI node, _y = tâm dọc; chiều rộng thật đo sau khi vẽ (render) để nối cạnh từ mép phải cha → mép trái con.
    var XNGANG = 270;
    function layoutNgang(root) {
        var nodes = [], edges = [], y = 0, maxD = 0;
        function place(n, depth, parent) {
            n._depth = depth; n._parent = parent; n._x = depth * XNGANG; maxD = Math.max(maxD, depth); nodes.push(n);
            var kids = (!n._collapsed && n.children && n.children.length) ? n.children : null;
            if (!kids) { n._y = y; y += YGAP + (n.sub ? 10 : 0); return; }
            kids.forEach(function (c) { edges.push([n, c]); place(c, depth + 1, n); });
            n._y = (kids[0]._y + kids[kids.length - 1]._y) / 2;
        }
        place(root, 0, null);
        var pad = 60; nodes.forEach(function (n) { n._x += pad; n._y += pad + 20; });
        return { nodes: nodes, edges: edges, w: (maxD + 1) * XNGANG + pad * 2, h: Math.max(y, YGAP) + pad * 2 + 40, ngang: true };
    }

    function create(container, opts) {
        opts = opts || {};
        var el = typeof container === "string" ? document.querySelector(container) : container;
        el.classList.add("sbmm"); el.innerHTML = "";
        var state = { tx: PAD, ty: PAD, scale: 1 };
        var KHOA_BC = "sbmm:bocuc", bocuc = opts.layout || (function () { try { return localStorage.getItem(KHOA_BC); } catch (e) { return null; } })() || "ngang";
        // 06/12/2026: KÉO THẢ TỪNG Ô — độ lệch người dùng kéo (theo id node + bố cục) cộng sau khi dàn trang; nhánh con đi theo ô cha.
        // opts.keoO === false: tắt; opts.luuViTri = "<khoá>": nhớ vị trí trong localStorage (sbmm:vt:<khoá>). Nút «Đặt lại vị trí» xoá hết.
        var KHOA_VT = opts.luuViTri ? "sbmm:vt:" + opts.luuViTri : null, viTri = {};
        try { if (KHOA_VT) viTri = JSON.parse(localStorage.getItem(KHOA_VT) || "{}") || {}; } catch (e) { viTri = {}; }
        function khoaO(n) { return bocuc + ":" + n.id; }
        function luuViTri() { if (KHOA_VT) try { localStorage.setItem(KHOA_VT, JSON.stringify(viTri)); } catch (e) { } }
        function apViTri(goc) {
            (function di(n, ox, oy) { var v = viTri[khoaO(n)]; if (v) { ox += v[0]; oy += v[1]; } n._x += ox; n._y += oy; if (!n._collapsed && n.children) n.children.forEach(function (c) { di(c, ox, oy); }); })(goc, 0, 0);
        }
        function lay1(d) { var l = bocuc === "tron" ? layout(d) : layoutNgang(d); if (opts.keoO !== false) apViTri(d); return l; }

        // Thanh công cụ
        var bar = document.createElement("div"); bar.className = "sbmm__bar";
        var tb = "<div class='sbmm__title'><i class='fas fa-diagram-project'></i> " + esc(opts.title || "Sơ đồ tư duy") +
            (opts.subtitle ? " <span class='sbmm-node__badge'>" + esc(opts.subtitle) + "</span>" : "") + "</div>";
        tb += "<span id='sbmmSlot' ></span><div class='sbmm__spacer'></div>";
        (opts.toolbar || []).forEach(function (t) {
            tb += "<button class='sbmm__btn " + (t.primary ? "sbmm__btn--p" : "") + "' data-tb='" + t.key + "'>" + (t.icon ? "<i class='" + t.icon + "'></i> " : "") + esc(t.label) + "</button>";
        });
        // 01/12/2026: công cụ chuyên nghiệp — tìm node, bố cục ngang/tròn, mở/thu gọn tất cả, toàn màn hình
        tb += "<input type='search' class='sbmm__tim' data-tim placeholder='Tìm trong sơ đồ…' title='Tìm node (Enter: node kế tiếp)'/>" +
            "<button class='sbmm__btn' data-bocuc title='Đổi bố cục: ngang ⇄ toả tròn'><i class='fas fa-sitemap'></i><span data-bc-ten></span></button>" +
            "<button class='sbmm__btn' data-mo='all' title='Mở tất cả nhánh'><i class='fas fa-angle-double-down'></i></button>" +
            "<button class='sbmm__btn' data-mo='gon' title='Thu gọn còn nhánh chính'><i class='fas fa-angle-double-up'></i></button>" +
            (opts.keoO !== false ? "<button class='sbmm__btn' data-datlai title='Đặt lại vị trí các ô đã kéo'><i class='fas fa-undo-alt'></i></button>" : "") +
            "<button class='sbmm__btn' data-full title='Toàn màn hình (Esc để thoát)'><i class='fas fa-expand-arrows-alt'></i></button>";
        tb += "<button class='sbmm__btn' data-zoom='in' title='Phóng to'><i class='fas fa-plus'></i></button>" +
            "<button class='sbmm__btn' data-zoom='out' title='Thu nhỏ'><i class='fas fa-minus'></i></button>" +
            "<button class='sbmm__btn' data-zoom='fit' title='Vừa khung (phím 0)'><i class='fas fa-compress'></i></button>";
        bar.innerHTML = tb; el.appendChild(bar);

        var vp = document.createElement("div"); vp.className = "sbmm__vp"; el.appendChild(vp);
        var world = document.createElement("div"); world.className = "sbmm__world"; vp.appendChild(world);
        var svg = document.createElementNS("http://www.w3.org/2000/svg", "svg"); svg.setAttribute("class", "sbmm__edges"); world.appendChild(svg);
        var hint = document.createElement("div"); hint.className = "sbmm__hint"; hint.innerHTML = (opts.keoO !== false ? "Kéo ô để sắp xếp · kéo nền" : "Kéo") + " để di chuyển · <b>Ctrl + lăn chuột</b> để phóng to · lăn chuột = cuộn trang · bấm đúp node để mở";
        vp.tabIndex = 0; vp.setAttribute("aria-label", "Sơ đồ tư duy — kéo để di chuyển, Ctrl + lăn chuột để phóng to, phím + − 0"); el.appendChild(hint);

        var api = { el: el, escape: esc, money: money };

        function applyTransform() { world.style.transform = "translate(" + state.tx + "px," + state.ty + "px) scale(" + state.scale + ")"; }

        function render() {
            closeMenu();
            var data = opts.data;
            Array.prototype.slice.call(world.querySelectorAll(".sbmm-node")).forEach(function (n) { n.remove(); });
            if (!data) { svg.innerHTML = ""; return; }
            var lay = lay1(data); el.classList.toggle("sbmm--ngang", !!lay.ngang);
            var bc = bar.querySelector("[data-bc-ten]"); if (bc) bc.textContent = lay.ngang ? " Ngang" : " Tròn";
            world.style.width = lay.w + "px"; world.style.height = lay.h + "px";
            svg.setAttribute("width", lay.w); svg.setAttribute("height", lay.h);
            // cạnh (toả tròn: nối TÂM node, cong hữu cơ)
            var p = "";
            lay.edges.forEach(function (e) {
                var a = e[0], b = e[1];
                var x1 = a._x, y1 = a._y, x2 = b._x, y2 = b._y;
                var dx = x2 - x1, dy = y2 - y1, len = Math.sqrt(dx * dx + dy * dy) || 1;
                var ox = -dy / len * len * 0.12, oy = dx / len * len * 0.12;
                var cx = (x1 + x2) / 2 + ox, cy = (y1 + y2) / 2 + oy;
                p += "<path d='M" + x1 + "," + y1 + " Q" + cx + "," + cy + " " + x2 + "," + y2 + "'/>";
            });
            if (!lay.ngang) svg.innerHTML = p;
            // node (đặt theo TÂM _x/_y, dịch -50% để toả tròn đều)
            lay.nodes.forEach(function (n) {
                var d = document.createElement("div");
                d.className = "sbmm-node" + (n.work ? " sbmm-node--work" : "") + (n._depth === 0 ? " sbmm-node--root" : "");
                d.style.left = n._x + "px"; d.style.top = n._y + "px"; d.style.transform = lay.ngang ? "translate(0,-50%)" : "translate(-50%,-50%)";
                n._el = d; d._sbmmNode = n; if (timThay && timThay.indexOf(n) >= 0) d.classList.add("sbmm-node--tim");
                if (n.color) d.style.borderLeftColor = n.color;
                var html = "<div class='sbmm-node__t'>" + (n.icon ? "<i class='" + n.icon + "' style='color:" + (n.color || "#6b7686") + "'></i>" : "") +
                    esc(n.title) + (n.badge ? "<span class='sbmm-node__badge'>" + esc(n.badge) + "</span>" : "") + "</div>";
                if (n.sub) html += "<div class='sbmm-node__s'>" + esc(n.sub) + "</div>";
                if (n.amount != null) html += "<div class='sbmm-node__amt'>" + money(n.amount) + " đ</div>";
                d.innerHTML = html;
                if (n.children && n.children.length) {
                    var tg = document.createElement("div"); tg.className = "sbmm-node__toggle";
                    tg.innerHTML = n._collapsed ? "+" : "−";
                    tg.onclick = function (ev) { ev.stopPropagation(); n._collapsed = !n._collapsed; render(); };
                    d.appendChild(tg);
                }
                d.onclick = function (ev) { ev.stopPropagation(); if (vuaKeo) return; openMenu(n, d); };
                // bấm đúp = hành động chính (vd. mở công việc); không có hành động → mở/thu nhánh
                d.ondblclick = function (ev) {
                    ev.stopPropagation(); closeMenu(); var a = ((opts.actionsFor ? opts.actionsFor(n) : []) || []).filter(function (x) { return !x.sep; })[0];
                    if (a && opts.onAction) opts.onAction(a.key, n, api); else if (n.children && n.children.length) { n._collapsed = !n._collapsed; render(); }
                };
                world.appendChild(d);
            });
            if (lay.ngang) {
                var q = "";
                lay.edges.forEach(function (e) {
                    var a = e[0], b = e[1], x1 = a._x + (a._el ? a._el.offsetWidth : 200), y1 = a._y, x2 = b._x, y2 = b._y, m = (x2 - x1) / 2;
                    q += "<path d='M" + x1 + "," + y1 + " C" + (x1 + m) + "," + y1 + " " + (x2 - m) + "," + y2 + " " + x2 + "," + y2 + "'" + (b.color ? " style='stroke:" + b.color + "55'" : "") + "/>";
                });
                svg.innerHTML = q;
            }
        }

        // ===== menu hành động =====
        var menuEl = null, selEl = null;
        function closeMenu() { if (menuEl) { menuEl.remove(); menuEl = null; } if (selEl) { selEl.classList.remove("sel"); selEl = null; } }
        function openMenu(node, nodeEl) {
            closeMenu();
            selEl = nodeEl; nodeEl.classList.add("sel");
            var acts = (opts.actionsFor ? opts.actionsFor(node) : []) || [];
            if (!acts.length) return;
            var m = document.createElement("div"); m.className = "sbmm-menu";
            var h = "<div class='sbmm-menu__h'>" + esc(node.title) + "</div>";
            acts.forEach(function (a) {
                if (a.sep) { h += "<div class='sbmm-menu__sep'></div>"; return; }
                h += "<div class='sbmm-menu__i " + (a.cls || "") + "' data-act='" + a.key + "'><i class='" + (a.icon || "fas fa-circle") + "'></i> " + esc(a.label) + "</div>";
            });
            m.innerHTML = h;
            var r = nodeEl.getBoundingClientRect(), er = el.getBoundingClientRect();
            m.style.left = Math.min(r.right - er.left + 6, el.clientWidth - 210) + "px";
            m.style.top = Math.min(r.top - er.top, el.clientHeight - 60) + "px";
            m.addEventListener("click", function (ev) {
                var it = ev.target.closest("[data-act]"); if (!it) return;
                var key = it.getAttribute("data-act"); closeMenu();
                if (opts.onAction) opts.onAction(key, node, api);
            });
            el.appendChild(m); menuEl = m;
        }

        // ===== pan + zoom =====
        var drag = null, vuaKeo = false;   // vuaKeo: vừa kéo xong → bỏ qua cú bấm (không mở menu node)
        // 06/12/2026: kéo chuột được từ BẤT KỲ chỗ nào (kể cả trên node) — kéo quá 4px là di chuyển sơ đồ, không mở menu; không bôi đen chữ khi kéo
        vp.addEventListener("mousedown", function (ev) {
            if (ev.button !== 0 || ev.target.closest(".sbmm-menu") || ev.target.closest(".sbmm-node__toggle")) return;
            var nd = opts.keoO !== false ? ev.target.closest(".sbmm-node") : null;
            drag = { x: ev.clientX, y: ev.clientY, tx: state.tx, ty: state.ty, keo: false, node: nd && nd._sbmmNode || null }; ev.preventDefault();
            if (drag.node) drag.v0 = (viTri[khoaO(drag.node)] || [0, 0]).slice();
            if (!ev.target.closest(".sbmm-node")) closeMenu();
            try { vp.focus({ preventScroll: true }); } catch (e) { }
        });
        w.addEventListener("mousemove", function (ev) {
            if (!drag) return;
            var dx = ev.clientX - drag.x, dy = ev.clientY - drag.y;
            if (!drag.keo && Math.abs(dx) + Math.abs(dy) < 5) return;
            if (!drag.keo) { drag.keo = true; vp.classList.add("dragging"); closeMenu(); }
            ev.preventDefault();
            if (drag.node) {   // kéo một ô (và nhánh con) — vẽ lại theo khung hình
                viTri[khoaO(drag.node)] = [drag.v0[0] + dx / state.scale, drag.v0[1] + dy / state.scale];
                if (!drag.hen) drag.hen = requestAnimationFrame(function () { if (drag) drag.hen = 0; render(); if (drag && drag.node && drag.node._el) drag.node._el.classList.add("sbmm-node--keo"); });
                return;
            }
            state.tx = drag.tx + dx; state.ty = drag.ty + dy; applyTransform();
        });
        w.addEventListener("mouseup", function () { if (drag && drag.keo && drag.node) { luuViTri(); if (drag.hen) cancelAnimationFrame(drag.hen); var nk = drag.node; drag = null; render(); drag = { keo: true, node: nk }; if (drag.node._el) drag.node._el.classList.remove("sbmm-node--keo"); } if (drag && drag.keo) { vuaKeo = true; setTimeout(function () { vuaKeo = false; }, 0); } drag = null; vp.classList.remove("dragging"); });
        vp.addEventListener("wheel", function (ev) {
            // 01/12/2026: lăn chuột thường → để trang cuộn bình thường (không bị sơ đồ "cuốn"); Ctrl/⌘ + lăn hoặc chụm trackpad → phóng to
            if (!ev.ctrlKey && !ev.metaKey) { hint.classList.add("sbmm__hint--nhac"); clearTimeout(vp._nhac); vp._nhac = setTimeout(function () { hint.classList.remove("sbmm__hint--nhac"); }, 1400); return; }
            ev.preventDefault();
            var r = vp.getBoundingClientRect(), cx = ev.clientX - r.left, cy = ev.clientY - r.top;
            var f = ev.deltaY < 0 ? 1.12 : 1 / 1.12, ns = Math.max(0.3, Math.min(2.2, state.scale * f));
            var k = ns / state.scale;
            state.tx = cx - (cx - state.tx) * k; state.ty = cy - (cy - state.ty) * k; state.scale = ns; applyTransform();
        }, { passive: false });
        // cảm ứng: 1 ngón — đặt trên ô thì kéo ô (và nhánh con), trên nền thì di chuyển sơ đồ; 2 ngón chụm để phóng to/thu nhỏ
        // 06/12/2026 (chủ dự án «cho điện thoại kéo được từng ô»): như chuột — ô dời theo ngón tay, nhớ vị trí (opts.luuViTri), ↺ đặt lại
        var chum = null;
        function kc(t) { var a = t[0], b = t[1]; return Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY); }
        vp.addEventListener("touchstart", function (ev) {
            if (ev.touches.length === 2) {
                if (drag && drag.keo && drag.node) luuViTri();
                drag = null; var r = vp.getBoundingClientRect();
                chum = { d: kc(ev.touches) || 1, s: state.scale, tx: state.tx, ty: state.ty, cx: (ev.touches[0].clientX + ev.touches[1].clientX) / 2 - r.left, cy: (ev.touches[0].clientY + ev.touches[1].clientY) / 2 - r.top };
                return;
            }
            if (ev.touches.length !== 1 || ev.target.closest(".sbmm-menu") || ev.target.closest(".sbmm-node__toggle")) return;
            var t = ev.touches[0], nd = opts.keoO !== false ? ev.target.closest(".sbmm-node") : null;
            drag = { x: t.clientX, y: t.clientY, tx: state.tx, ty: state.ty, keo: false, node: nd && nd._sbmmNode || null };
            if (drag.node) drag.v0 = (viTri[khoaO(drag.node)] || [0, 0]).slice();
        }, { passive: true });
        vp.addEventListener("touchmove", function (ev) {
            if (chum && ev.touches.length === 2) {
                ev.preventDefault();
                var ns = Math.max(0.3, Math.min(2.2, chum.s * kc(ev.touches) / chum.d)), k = ns / chum.s;
                state.tx = chum.cx - (chum.cx - chum.tx) * k; state.ty = chum.cy - (chum.cy - chum.ty) * k; state.scale = ns; applyTransform(); vuaKeo = true;
                return;
            }
            if (!drag || ev.touches.length !== 1) return; var t = ev.touches[0], dx = t.clientX - drag.x, dy = t.clientY - drag.y;
            if (!drag.keo && Math.abs(dx) + Math.abs(dy) < 6) return;
            if (!drag.keo) { drag.keo = true; closeMenu(); }
            ev.preventDefault();
            if (drag.node) {
                viTri[khoaO(drag.node)] = [drag.v0[0] + dx / state.scale, drag.v0[1] + dy / state.scale];
                if (!drag.hen) drag.hen = requestAnimationFrame(function () { if (drag) drag.hen = 0; render(); if (drag && drag.node && drag.node._el) drag.node._el.classList.add("sbmm-node--keo"); });
                return;
            }
            state.tx = drag.tx + dx; state.ty = drag.ty + dy; applyTransform();
        }, { passive: false });
        function hetCham(ev) {
            if (chum) { if (!ev.touches || ev.touches.length < 2) { chum = null; setTimeout(function () { vuaKeo = false; }, 350); } return; }
            if (drag && drag.keo && drag.node) { luuViTri(); if (drag.hen) cancelAnimationFrame(drag.hen); drag.hen = 0; render(); }   // vẽ chốt vị trí cuối (không chờ khung hình)
            if (drag && drag.keo) { vuaKeo = true; setTimeout(function () { vuaKeo = false; }, 350); }
            drag = null;
        }
        vp.addEventListener("touchend", hetCham); vp.addEventListener("touchcancel", hetCham);

        function fit() {
            if (!opts.data) return;
            var lay = lay1(opts.data);
            var sw = vp.clientWidth || el.clientWidth, sh = vp.clientHeight || el.clientHeight;
            var s = Math.min((sw - 2 * PAD) / lay.w, (sh - 2 * PAD) / lay.h, 1), s0 = s; s = Math.max(opts.minFit || 0.3, s);
            state.scale = s; state.tx = PAD; state.ty = Math.max(PAD, (sh - lay.h * s) / 2);
            // 06/12/2026: opts.minFit (vd 0.85) — sơ đồ cao hơn khung thì giữ chữ dễ đọc, căn GỐC giữa khung (kéo để xem phần còn lại)
            if (s > s0 && lay.nodes && lay.nodes[0]) state.ty = sh / 2 - lay.nodes[0]._y * s;
            applyTransform();
        }

        bar.addEventListener("click", function (ev) {
            var z = ev.target.closest("[data-zoom]"), t = ev.target.closest("[data-tb]");
            if (z) { var k = z.getAttribute("data-zoom"); if (k === "fit") fit(); else { state.scale = Math.max(0.3, Math.min(2.2, state.scale * (k === "in" ? 1.15 : 1 / 1.15))); applyTransform(); } }
            if (t && opts.onToolbar) opts.onToolbar(t.getAttribute("data-tb"), api);
            if (ev.target.closest("[data-bocuc]")) { bocuc = bocuc === "tron" ? "ngang" : "tron"; try { localStorage.setItem(KHOA_BC, bocuc); } catch (e) { } render(); fit(); }
            var mo = ev.target.closest("[data-mo]"); if (mo && opts.data) { moTatCa(opts.data, mo.getAttribute("data-mo") === "all"); render(); fit(); }
            if (ev.target.closest("[data-datlai]")) { viTri = {}; luuViTri(); render(); fit(); }
            if (ev.target.closest("[data-full]")) { if (document.fullscreenElement) document.exitFullscreen(); else if (el.requestFullscreen) el.requestFullscreen().then(function () { setTimeout(fit, 120); }); }
        });
        document.addEventListener("fullscreenchange", function () { if (el.isConnected) setTimeout(fit, 120); });
        function moTatCa(n, mo, d) { d = d || 0; if (n.children && n.children.length) { n._collapsed = mo ? false : d >= 1; n.children.forEach(function (c) { moTatCa(c, mo, d + 1); }); } }
        // tìm node: tô sáng, mở nhánh cha, Enter = node kế tiếp và đưa vào giữa khung
        var timThay = [], timI = 0;
        function chuanT(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d"); }
        function denNode(n) {
            if (!n) return; for (var p = n._parent; p; p = p._parent) p._collapsed = false; render();
            var r = vp.getBoundingClientRect(), x = n._x + (n._el ? n._el.offsetWidth / 2 : 0) * (bocuc === "tron" ? 0 : 1);
            state.scale = Math.max(state.scale, 0.9); state.tx = r.width / 2 - x * state.scale; state.ty = r.height / 2 - n._y * state.scale; applyTransform();
            if (n._el) { n._el.classList.add("sbmm-node--den"); setTimeout(function () { if (n._el) n._el.classList.remove("sbmm-node--den"); }, 1200); }
        }
        var $tim = bar.querySelector("[data-tim]"), henTim;
        $tim.addEventListener("input", function () {
            clearTimeout(henTim); var q = chuanT($tim.value.trim());
            henTim = setTimeout(function () {
                timThay = []; timI = 0;
                (function quet(n) { if (!n) return; if (q && chuanT(n.title + " " + (n.sub || "")).indexOf(q) >= 0) timThay.push(n); (n.children || []).forEach(function (c) { c._parent = n; quet(c); }); })(opts.data);
                if (timThay.length) denNode(timThay[0]); else render();
                $tim.title = q ? (timThay.length ? timThay.length + " kết quả — Enter: kế tiếp" : "Không thấy") : "Tìm node";
                $tim.classList.toggle("sbmm__tim--khong", !!q && !timThay.length);
            }, 250);
        });
        $tim.addEventListener("keydown", function (ev) { if (ev.key === "Enter" && timThay.length) { ev.preventDefault(); timI = (timI + 1) % timThay.length; denNode(timThay[timI]); } });
        // phím tắt khi đang ở trong sơ đồ: + − 0
        el.addEventListener("keydown", function (ev) {
            if (ev.target.closest("input, textarea, select")) return;
            if (ev.key === "+" || ev.key === "=") { state.scale = Math.min(2.2, state.scale * 1.15); applyTransform(); ev.preventDefault(); }
            else if (ev.key === "-") { state.scale = Math.max(0.3, state.scale / 1.15); applyTransform(); ev.preventDefault(); }
            else if (ev.key === "0") { fit(); ev.preventDefault(); }
        });
        el.addEventListener("click", function (ev) { if (!ev.target.closest(".sbmm-menu") && !ev.target.closest(".sbmm-node")) closeMenu(); });

        // ===== modal helper =====
        function openModal(title, bodyHtml, onOk, okLabel) {
            closeModal();
            var mk = document.createElement("div"); mk.className = "sbmm-mask"; mk.id = "sbmmMask";
            mk.innerHTML = "<div class='sbmm-modal'><div class='sbmm-modal__h'><b>" + esc(title) + "</b><button data-x>&times;</button></div>" +
                "<div class='sbmm-modal__b'>" + bodyHtml + "</div>" +
                "<div class='sbmm-modal__f'><button class='sbmm__btn' data-x>Đóng</button>" +
                (onOk ? "<button class='sbmm__btn sbmm__btn--p' data-ok><i class='fas fa-floppy-disk'></i> " + esc(okLabel || "Lưu") + "</button>" : "") + "</div></div>";
            document.body.appendChild(mk);
            mk.addEventListener("click", function (ev) {
                if (ev.target.hasAttribute("data-x") || ev.target === mk) closeModal();
                if (ev.target.closest("[data-ok]") && onOk) onOk(mk);
            });
        }
        function closeModal() { var m = document.getElementById("sbmmMask"); if (m) m.remove(); }

        api.refresh = render; api.fit = fit;
        api.setData = function (d, giuKhung) { opts.data = d; render(); if (!giuKhung) fit(); };   // giuKhung: vẽ lại không căn lại khung (dữ liệu cập nhật tại chỗ)
        api.openModal = openModal; api.closeModal = closeModal;
        api.getState = function () { return state; };

        render();
        setTimeout(fit, 30);
        return api;
    }

    w.SBMindmap = { create: create, esc: esc, money: money };
})(window);

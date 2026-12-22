                (function () {
                    "use strict";
                    var button = document.getElementById("btnPayrollScrollTop");
                    if (!button) return;
                    var showAfter = 250;
                    var activeScrollContainer = window;
                    function isWindowContainer(element) {
                        return element === window || element === document || element === document.body || element === document.documentElement;
                    }
                    function isScrollable(element) {
                        if (!element || isWindowContainer(element)) return false;
                        var style = window.getComputedStyle(element);
                        var overflowY = style.overflowY;
                        return (overflowY === "auto" || overflowY === "scroll") && element.scrollHeight > element.clientHeight + 5;
                    }
                    function findScrollableParent(element) {
                        var current = element;
                        while (current && current !== document.body && current !== document.documentElement) {
                            if (isScrollable(current)) return current;
                            current = current.parentElement;
                        }
                        return window;
                    }
                    function getWindowScrollTop() {
                        return window.pageYOffset || document.documentElement.scrollTop || document.body.scrollTop || 0;
                    }
                    function getScrollTop(container) {
                        return isWindowContainer(container) ? getWindowScrollTop() : (container ? container.scrollTop : 0);
                    }
                    function updateButton(container) {
                        var target = container || activeScrollContainer || window;
                        button.classList.toggle("show", getScrollTop(target) > showAfter);
                    }
                    function scrollToTop(container) {
                        var target = container || activeScrollContainer || window;
                        if (isWindowContainer(target)) {
                            window.scrollTo({ top: 0, left: 0, behavior: "smooth" });
                            return;
                        }
                        if (typeof target.scrollTo === "function") {
                            target.scrollTo({ top: 0, left: 0, behavior: "smooth" });
                        } else {
                            target.scrollTop = 0;
                        }
                    }
                    document.addEventListener("scroll", function (event) {
                        var target = event.target;
                        if (target === document || target === document.documentElement || target === document.body) {
                            activeScrollContainer = window;
                        } else {
                            activeScrollContainer = findScrollableParent(target);
                        }
                        updateButton(activeScrollContainer);
                    }, true);
                    window.addEventListener("scroll", function () {
                        activeScrollContainer = window;
                        updateButton(window);
                    }, { passive: true });
                    button.addEventListener("click", function () {
                        scrollToTop(activeScrollContainer);
                    });
                    updateButton(window);
                })();
                        (function (window, $) {
                    "use strict";

                    var dataKey = "commonGridLayout";
                    var gridEvents = [
                        "dataBound",
                        "columnResize",
                        "columnShow",
                        "columnHide",
                        "columnLock",
                        "columnUnlock",
                        "columnReorder"
                    ];

                    function findGrids(root) {
                        return $(root || document)
                            .find(".k-grid")
                            .addBack(".k-grid");
                    }

                    function attach(element) {
                        var $element = $(element);
                        var grid = $element.data("kendoGrid");
                        var existing = $element.data(dataKey);

                        if (!grid) return;

                        if (existing && existing.grid === grid) {
                            existing.schedule();
                            return;
                        }

                        if (existing) existing.dispose();

                        var frame = null;
                        var disposed = false;
                        var observed = new Set();
                        var sizes = new WeakMap();

                        /*
                         * Theo dõi kích thước khung và bảng con:
                         * - Khung đổi kích thước khi co giãn layout.
                         * - Bảng đổi chiều cao khi dữ liệu xuống dòng/font tải xong.
                         */
                        var observer = new ResizeObserver(function (entries) {
                            var changed = false;

                            entries.forEach(function (entry) {
                                var rect = entry.contentRect;
                                var size = rect.width.toFixed(1)
                                    + ":" + rect.height.toFixed(1);

                                if (sizes.get(entry.target) !== size) {
                                    sizes.set(entry.target, size);
                                    changed = true;
                                }
                            });

                            if (changed) schedule();
                        });

                        function updateObservedElements() {
                            var next = new Set([element]);

                            if (element.parentElement) {
                                next.add(element.parentElement);
                            }

                            $element.children(
                                ".k-grid-content, .k-grid-content-locked"
                            ).each(function () {
                                // Chỉ quan sát viewport bên phải.
                                // Chiều cao viewport bên trái do hàm align cập nhật.
                                if ($(this).hasClass("k-grid-content")) {
                                    next.add(this);
                                }

                                $(this).children("table").each(function () {
                                    next.add(this);
                                });
                            });

                            observed.forEach(function (node) {
                                if (!next.has(node)) {
                                    observer.unobserve(node);
                                }
                            });

                            next.forEach(function (node) {
                                if (!observed.has(node)) {
                                    observer.observe(node);
                                }
                            });

                            observed = next;
                        }

                        function alignScrollbars() {
                            var $content = $element.children(".k-grid-content");
                            var $locked = $element.children(".k-grid-content-locked");

                            // Grid không có cột khóa không cần căn hai bên.
                            if (!$content.length || !$locked.length) return;

                            var content = $content[0];
                            var locked = $locked[0];
                            var height = content.getBoundingClientRect().height;

                            if (height <= 0) return;

                            /*
                             * Kendo thường trừ chiều cao scrollbar khỏi vùng khóa.
                             * Đặt lại cùng chiều cao ngoài để hai scrollbar ngang nhau.
                             */
                            if (Math.abs(
                                locked.getBoundingClientRect().height - height
                            ) > 0.5) {
                                $locked.outerHeight(height);
                            }

                            // Giữ vị trí cuộn dọc sau khi cập nhật kích thước.
                            if (locked.scrollTop !== content.scrollTop) {
                                locked.scrollTop = content.scrollTop;
                            }
                        }

                        function refreshLayout() {
                            frame = null;

                            if (disposed) return;

                            if (!element.isConnected) {
                                dispose();
                                return;
                            }

                            if (!$element.is(":visible")) return;

                            var $content = $element.children(".k-grid-content");
                            var scrollTop = $content.scrollTop();
                            var scrollLeft = $content.scrollLeft();

                            // Để Kendo tính chiều rộng cột và đồng bộ chiều cao hàng.
                            grid.resize(true);

                            // Căn lại sau resize vì Kendo vừa tính lại vùng khóa.
                            alignScrollbars();

                            // Giữ vị trí đang xem.
                            if ($content.length) {
                                $content.scrollTop(scrollTop);
                                $content.scrollLeft(scrollLeft);

                                $element.children(".k-grid-content-locked")
                                    .scrollTop(scrollTop);

                                $element.children(".k-grid-header")
                                    .children(".k-grid-header-wrap")
                                    .scrollLeft(scrollLeft);
                            }

                            updateObservedElements();
                        }

                        function schedule() {
                            if (disposed || frame !== null) return;

                            frame = window.requestAnimationFrame(refreshLayout);
                        }

                        function dispose() {
                            if (disposed) return;

                            disposed = true;

                            if (frame !== null) {
                                window.cancelAnimationFrame(frame);
                            }

                            observer.disconnect();

                            gridEvents.forEach(function (name) {
                                grid.unbind(name, schedule);
                            });

                            $element.removeData(dataKey);
                        }

                        gridEvents.forEach(function (name) {
                            grid.bind(name, schedule);
                        });

                        $element.data(dataKey, {
                            grid: grid,
                            schedule: schedule,
                            dispose: dispose
                        });

                        updateObservedElements();
                        schedule();
                    }

                    window.CommonGridLayout = {
                        init: function (root) {
                            findGrids(root).each(function () {
                                attach(this);
                            });
                        },

                        refresh: function (root) {
                            this.init(root);
                        },

                        // Gọi trước khi xóa/thay nội dung partial có grid.
                        dispose: function (root) {
                            findGrids(root).each(function () {
                                var state = $(this).data(dataKey);
                                if (state) state.dispose();
                            });
                        }
                    };

                    $(function () {
                        CommonGridLayout.init();

                        // Cập nhật lần nữa sau khi font hoàn tất.
                        if (document.fonts && document.fonts.ready) {
                            document.fonts.ready.then(function () {
                                CommonGridLayout.refresh();
                            });
                        }

                        // Các vùng trước đó bị ẩn nay được hiển thị.
                        $(document).on(
                            "shown.bs.tab.commonGridLayout " +
                            "shown.bs.collapse.commonGridLayout " +
                            "shown.bs.modal.commonGridLayout",
                            function () {
                                CommonGridLayout.refresh();
                            }
                        );

                        $(window).on("resize.commonGridLayout", function () {
                            CommonGridLayout.refresh();
                        });
                    });

                })(window, jQuery);
                        (function (window, document, $) {
                    "use strict";

                    var DEFAULT_GAP = 0;       // khoảng trống giữa đáy section và đáy màn hình (px) – lề 31px nằm TRONG section (padding-bottom, hn-shared.css)
                    var MIN_SECTION = 320;     // chiều cao tối thiểu của section (px)
                    var MIN_FILL = 413;        // chiều cao tối thiểu của danh sách / cây / khối lấp đầy (px) — 04/12/2026: 200→413 (chủ dự án: không được co; phần trên dày thì trang cuộn). Bảng dữ liệu dùng MIN_GRID
                    var KHOANG_DAY = 26;       // 06/12/2026: khoảng cách đáy bảng lấp đầy → mép trên chân trang cố định
                    var MIN_GRID = 443;        // 04/12/2026: bảng dữ liệu (Kendo Grid/TreeList) lấp đầy nhưng KHÔNG thấp hơn 443px — phần trên dày thì trang cuộn
                    var MOBILE_MAX = 767.98;   // màn hình nhỏ hơn: để trang cuộn bình thường

                    var html = document.documentElement;
                    var sec = null, timer = null, busy = false, tFit = 0;

                    /* Vùng cuộn của view – khối con trực tiếp của #idpagebodywrapper, theo thứ tự ưu tiên:
                         1) section.content   2) section   3) div
                       Có nhiều khối cùng loại thì lấy khối đang hiển thị và cao nhất (bỏ qua .content-header,
                       script/style, khối ẩn). Khối được chọn gắn thuộc tính data-fit-scroll để CSS nhận biết. */
                    var SCROLL_SELECTORS = [
                        "#idpagebodywrapper > section.content",
                        "#idpagebodywrapper > section",
                        "#idpagebodywrapper > main",   // 04/12/2026: view dùng <main> (vd ChiPhiDuAn) — trước rơi xuống «> div» chọn nhầm thanh AI cao 0px → trang không cuộn được
                        "#idpagebodywrapper > div"
                    ];

                    /* 06/12/2026: view «phẳng» — thanh tab, thanh lọc, LƯỚI đứng thẳng trong #idpagebodywrapper, không có khung bọc (vd /Luong/LuongKhoan bọc bởi
                       LuongController.WrapTab) → trước chọn nhầm thanh lọc làm khung cuộn, lưới 62px, đáy điện thoại cách 343px. Gom các khối nội dung (giữ thứ tự,
                       bỏ thanh AI/script/style/link/lớp phủ) vào một <div class="sb-boc-trang"> — chỉ khi có lưới Kendo là con trực tiếp và chưa có section/main. */
                    function bocTrangPhang() {
                        var w = document.getElementById("idpagebodywrapper");
                        if (!w || w.querySelector(":scope > section, :scope > main, :scope > .sb-boc-trang")) return;
                        var luoi = Array.prototype.filter.call(w.children, function (c) { return /\bk-(grid|treelist)\b/.test(c.className); });
                        if (!luoi.length) return;
                        var boc = document.createElement("div"); boc.className = "sb-boc-trang";
                        var con = Array.prototype.filter.call(w.children, function (c) {
                            if (/^(SCRIPT|STYLE|LINK|TEMPLATE)$/.test(c.tagName) || c.id === "sbAiBar") return false;
                            var cs = getComputedStyle(c); return cs.position !== "fixed" && cs.position !== "absolute";
                        });
                        w.insertBefore(boc, con[0]);
                        con.forEach(function (c) { boc.appendChild(c); });
                    }
                    function getSection() {
                        bocTrangPhang();
                        for (var i = 0; i < SCROLL_SELECTORS.length; i++) {
                            var list = Array.prototype.filter.call(document.querySelectorAll(SCROLL_SELECTORS[i]), function (el) {
                                return !el.classList.contains("content-header") && el.id !== "sbAiBar" && el.offsetHeight > 40 && $(el).is(":visible");   // 04/12: bỏ khối rỗng / thanh AI
                            });
                            if (list.length) {
                                var best = list.reduce(function (a, b) { return b.scrollHeight > a.scrollHeight ? b : a; });
                                markScroll(best);
                                return best;
                            }
                        }
                        markScroll(null);
                        return null;
                    }

                    var marked = null;
                    function markScroll(el) {
                        if (marked === el) return;
                        if (marked) marked.removeAttribute("data-fit-scroll");
                        if (el) el.setAttribute("data-fit-scroll", "");
                        marked = el;
                    }

                    function isMobile() {
                        /* 04/12/2026 (chủ dự án): bảng LẤP ĐẦY màn ở MỌI độ rộng (cả điện thoại) khi màn cao hơn 413px — trước tắt fit khi rộng ≤ 767px
                           → bảng dừng ở 443px, dưới bảng trống. Chỉ tắt khi màn thấp (≤ 413px, vd điện thoại xoay ngang) để trang cuộn tự nhiên. */
                        return window.innerHeight <= MIN_FILL;
                    }

                    function disable() {
                        html.removeAttribute("data-fit-content");
                        if (sec) { sec.style.height = ""; sec.style.minHeight = ""; if (sec.__hnPbDat) { sec.style.removeProperty("padding-bottom"); sec.__hnPbDat = false; } }
                    }

                    /* Tự chọn grid cần lấp đầy – view KHÔNG cần khai báo gì:
                       - Lấy các grid Kendo đang hiển thị trong section (bỏ grid trong popup/modal/grid khác);
                       - Lấy grid nằm dưới cùng + các grid NẰM CÙNG HÀNG với nó (2 grid đặt cạnh nhau
                         trong .row > .col-* đều được kéo cao bằng nhau);
                       - Chỉ lấp đầy khi phía dưới hàng grid đó không còn nội dung đáng kể (≤ MAX_BELOW px),
                         để không đẩy các khối khác (biểu đồ, ghi chú...) xuống khuất.
                       Ngoại lệ (tùy chọn): phần tử có data-fit-fill được ưu tiên; section data-fit-fill="off" thì bỏ qua. */
                    var MAX_BELOW = 120;
                    var SAME_ROW = 40;   // chênh lệch mép trên ≤ 40px coi là cùng hàng
                    var SKIP_PARENTS = ".k-grid, .k-window, .modal, .k-popup, .k-animation-container, .k-treelist, [data-fit-skip]";   // 05/12: [data-fit-skip] = khung tự lo chiều cao (vd tab Việc hôm nay)

                    function offsetInSection(el, edge) {
                        var r = el.getBoundingClientRect();
                        return r[edge] - sec.getBoundingClientRect().top + sec.scrollTop;
                    }

                    function getFillTargets() {
                        if (sec.getAttribute("data-fit-fill") === "off") return [];

                        var marked = $(sec).find("[data-fit-fill]").filter(":visible").get();
                        if (marked.length) return marked;

                        var grids = $(sec).find(".k-grid").filter(function () {
                            return $(this).is(":visible") && !$(this).parents(SKIP_PARENTS).length;
                        }).get();
                        // 06/12/2026: trang KHÔNG có lưới Kendo → khung bảng thường của bộ báo cáo mẫu (.sbm-bang-boc) / danh sách tệp Hồ sơ dự án (.tda-files) cũng lấp đầy màn còn trống (tối thiểu 413px — CSS)
                        if (!grids.length) grids = $(sec).find(".sbm-bang-boc, .tda-files, .dmn-bang").filter(function () {
                            return $(this).is(":visible") && !$(this).parents(SKIP_PARENTS).length && !this.hasAttribute("data-no-min");
                        }).get();
                        if (!grids.length) return [];

                        // Grid nằm dưới cùng (theo mép trên) và các grid cùng hàng với nó
                        var lastTop = Math.max.apply(null, grids.map(function (g) { return offsetInSection(g, "top"); }));
                        var row = grids.filter(function (g) { return lastTop - offsetInSection(g, "top") <= SAME_ROW; });

                        // Nội dung còn lại phía dưới hàng grid (bỏ padding đáy section)
                        var padB = parseFloat(getComputedStyle(sec).paddingBottom) || 0;
                        var rowBottom = Math.max.apply(null, row.map(function (g) { return offsetInSection(g, "bottom"); }));
                        // 03/12/2026: «phần dưới» = các khối NẰM DƯỚI lưới theo dòng chảy dọc (anh em phía sau ở mỗi cấp cha),
                        // KHÔNG tính cột đứng cạnh (vd cột «Lọc nhanh», cây đơn vị cao hơn lưới) và không dùng sec.scrollHeight
                        // (section đã bị fit cố định cao bằng màn hình) — trước đây 2 trường hợp này làm fit bỏ qua lưới.
                        var below = Math.max.apply(null, row.map(function (g) { return khoiDuoi(g); }));
                        void rowBottom;
                        return below <= MAX_BELOW ? row : [];
                    }

                    /* Khoảng bao ngoài phía dưới grid tính tới section: margin-bottom của grid và các khối bọc,
                       padding-bottom + viền đáy của khối bọc (card-body, card, col...). Không phụ thuộc chiều cao
                       các cột bên cạnh nên 2 grid cùng hàng luôn có đáy thẳng nhau. */
                    function khoiDuoi(el) {   // tổng chiều cao các khối trong dòng chảy dọc nằm sau el (tới section)
                        var tong = 0, node = el;
                        while (node && node !== sec) {
                            var cha = node.parentElement; if (!cha) break;
                            var day = node.getBoundingClientRect().bottom;
                            for (var sib = node.nextElementSibling; sib; sib = sib.nextElementSibling) {
                                if (/^(SCRIPT|STYLE|TEMPLATE)$/.test(sib.tagName)) continue;
                                var ss = getComputedStyle(sib);
                                if (ss.display === "none" || ss.position === "absolute" || ss.position === "fixed") continue;
                                if (sib.getBoundingClientRect().top < day - 2) continue;   // đứng cạnh (cùng hàng), không nằm dưới
                                tong += sib.offsetHeight + (parseFloat(ss.marginTop) || 0) + (parseFloat(ss.marginBottom) || 0);
                            }
                            if (cha === sec) break;
                            node = cha;
                        }
                        return tong;
                    }
                    /* 06/12/2026: khối lấp đầy (bảng…) đứng CUỐI trong một khung có đệm/viền (thẻ bọc) nhưng sau nó còn <script> → quy tắc
                       «cách khối dưới 26px» (:not(:last-child), sb-chuan-giao-dien.css mục 3) vẫn cộng lề dưới 26px → trong thẻ dưới bảng dư 36px, trên 10px
                       (/BacLuong, /BangLuong, /ChiPhiDuAn…). Bỏ lề dưới thừa đó (inline, có ghi nhớ để trả lại khi sau nó xuất hiện khối khác). */
                    function laSauHien(node) {
                        for (var sib = node.nextElementSibling; sib; sib = sib.nextElementSibling) {
                            if (/^(SCRIPT|STYLE|TEMPLATE)$/.test(sib.tagName)) continue;
                            var ss = getComputedStyle(sib);
                            if (ss.display !== "none" && ss.position !== "absolute" && ss.position !== "fixed" && sib.offsetHeight > 0) return true;
                        }
                        return false;
                    }
                    var daBoLe = [];
                    function boLeCuoi(el) {
                        // trả lại các khối đã bỏ lề mà nay phía sau có khối hiện ra
                        daBoLe = daBoLe.filter(function (n) { if (n.isConnected && !laSauHien(n)) return true; n.style.removeProperty("margin-bottom"); n.__hnMb0 = false; return false; });
                        for (var cha = el.parentElement; cha && cha !== sec; cha = cha.parentElement) {
                            var cs = getComputedStyle(cha);
                            var coKhung = (parseFloat(cs.paddingBottom) || 0) + (parseFloat(cs.borderBottomWidth) || 0) > 0 || /flex|grid/.test(cs.display);   // lề dưới con không gộp ra ngoài khung
                            var sau = laSauHien(cha);
                            if (!coKhung && sau) return;   // lề dưới con gộp ra ngoài, làm khoảng cách thật với khối phía sau → giữ
                            var lc = null;   // khối nhìn thấy cuối cùng trong khung (bỏ qua script/style/ẩn/định vị tuyệt đối)
                            for (var c = cha.lastElementChild; c; c = c.previousElementSibling) {
                                if (/^(SCRIPT|STYLE|TEMPLATE)$/.test(c.tagName)) continue;
                                var ss = getComputedStyle(c);
                                if (ss.display !== "none" && ss.position !== "absolute" && ss.position !== "fixed" && c.offsetHeight > 0) { lc = c; break; }
                            }
                            if (lc && !lc.__hnMb0 && !lc.style.getPropertyValue("margin-bottom") && (parseFloat(getComputedStyle(lc).marginBottom) || 0) > 0) {
                                lc.style.setProperty("margin-bottom", "0px", "important"); lc.__hnMb0 = true; daBoLe.push(lc);
                            }
                            if (sau) return;
                        }
                    }
                    // 06/12/2026: lề dưới «cuối cùng» của el (lề của el + các cha khi el là khối cuối, cha không đệm/viền dưới) — được phép nằm dưới chân trang
                    function leCuoi(el) {
                        var tong = 0, node = el;
                        while (node && node !== sec) {
                            tong += parseFloat(getComputedStyle(node).marginBottom) || 0;
                            for (var sib = node.nextElementSibling; sib; sib = sib.nextElementSibling) {
                                if (/^(SCRIPT|STYLE|TEMPLATE)$/.test(sib.tagName)) continue;
                                var ss = getComputedStyle(sib);
                                if (ss.display !== "none" && ss.position !== "absolute" && ss.position !== "fixed" && sib.offsetHeight > 0) return tong;   // còn khối phía dưới → dừng
                            }
                            var cha = node.parentElement; if (!cha || cha === sec) break;
                            var cs = getComputedStyle(cha);
                            if ((parseFloat(cs.paddingBottom) || 0) + (parseFloat(cs.borderBottomWidth) || 0) > 0) return tong;
                            node = cha;
                        }
                        return tong;
                    }
                    function spaceBelow(el) {
                        var below = 0, node = el;
                        while (node && node !== sec) {
                            below += parseFloat(getComputedStyle(node).marginBottom) || 0;
                            // 03/12/2026: cộng cả các khối nằm DƯỚI phần tử trong cùng cha (vd thanh «Sao chép bảng / Xuất Excel» sau lưới)
                            // — trước đây bỏ qua nên trang dư đúng chiều cao các khối đó và phải cuộn.
                            for (var sib = node.nextElementSibling; sib; sib = sib.nextElementSibling) {
                                if (/^(SCRIPT|STYLE|TEMPLATE)$/.test(sib.tagName)) continue;
                                var ss = getComputedStyle(sib);
                                if (ss.display === "none" || ss.position === "absolute" || ss.position === "fixed") continue;
                                var pd = getComputedStyle(sib.parentElement);
                                if (/flex/.test(pd.display) && !/column/.test(pd.flexDirection)) continue;   // cùng hàng ngang, không nằm dưới
                                below += sib.offsetHeight + (parseFloat(ss.marginTop) || 0) + (parseFloat(ss.marginBottom) || 0);
                            }
                            var p = node.parentElement;
                            if (!p || p === sec) break;
                            var ps = getComputedStyle(p);
                            below += (parseFloat(ps.paddingBottom) || 0) + (parseFloat(ps.borderBottomWidth) || 0);
                            node = p;
                        }
                        return below;
                    }

                    /* 06/12/2026 (chủ dự án: «thành phần cuối của màn hình phải lấp đầy, cách mép màn hình 26px; bảng ≥413px»).
                       Công thức fit() chỉ biết lề của chính lưới; còn đệm/lề của khung bọc (card, card-body, page-wrapper…) khác nhau từng view
                       → đáy thành phần cuối lệch 34–64px. Bước này ĐO đáy thành phần NHÌN THẤY cuối cùng (có nền/viền/bóng/chữ/ô/bảng — bỏ qua
                       khung bọc trong suốt) khi cuộn hết khung, rồi: có bảng lấp đầy → bù vào chiều cao bảng (không thấp hơn 413/443);
                       còn lại → chỉnh đệm đáy khung. Phần bù nhớ ở el.__hnBu để lần fit sau ra cùng kết quả (không lặp ResizeObserver).
                       Bỏ qua trang chủ (#sbDashboard có hook riêng sbGianLuoiTrangChu), khung data-fit-nodaycan, chân trang không cố định. */
                    var KHOI_NGUYEN = /^(IMG|CANVAS|SVG|INPUT|SELECT|TEXTAREA|BUTTON|TABLE|IFRAME|VIDEO|svg)$/;
                    function coHop(cs) {
                        if (parseFloat(cs.borderBottomWidth) > 0 && cs.borderBottomStyle !== "none") return true;
                        if (cs.boxShadow && cs.boxShadow !== "none") return true;
                        var m = /rgba?\(([^)]+)\)/.exec(cs.backgroundColor || "");
                        if (m) { var p = m[1].split(","); if (p.length < 4 || parseFloat(p[3]) > 0) return true; }
                        return !!cs.backgroundImage && cs.backgroundImage !== "none";
                    }
                    function coChu(el) { for (var n = el.firstChild; n; n = n.nextSibling) if (n.nodeType === 3 && /\S/.test(n.nodeValue)) return true; return false; }
                    var cuoiEl = null;   // thành phần nhìn thấy có đáy thấp nhất (lần đo gần nhất)
                    var gianEl = null;   // 06/12/2026 tối: phần tử đang được kéo giãn — nhớ ở đây (không chỉ sec.__hnGEl: khung trang đổi/ghi đè thì mất dấu → khối kẹt min-height cũ, vd «Giá trị theo loại tài sản» cao 316px khi mở thẳng #gia-tri)
                    function dayNhinThay() {
                        var goc = sec.getBoundingClientRect().top - sec.scrollTop, max = 0, dem = 0; cuoiEl = null;
                        (function di(cha, kep) {
                            for (var el = cha.firstElementChild; el; el = el.nextElementSibling) {
                                if (++dem > 5000) return;
                                if (/^(SCRIPT|STYLE|TEMPLATE|LINK|META)$/.test(el.tagName)) continue;
                                var cs = getComputedStyle(el);
                                if (cs.display === "none" || cs.visibility === "hidden" || cs.position === "fixed" || cs.position === "absolute") continue;
                                if (cs.display === "contents") { di(el, kep); continue; }
                                var r = el.getBoundingClientRect(); if (r.height < 1 || r.width < 1) continue;
                                var b = Math.min(r.bottom, kep), lop = el.getAttribute("class") || "";
                                if (KHOI_NGUYEN.test(el.tagName) || /\bk-(grid|treelist|chart|widget)\b/.test(lop) || coHop(cs) || coChu(el)) { if (b > max) { max = b; cuoiEl = el; } continue; }
                                di(el, cs.overflowY !== "visible" ? Math.min(kep, r.bottom) : kep);
                            }
                        })(sec, Infinity);
                        return max ? max - goc : 0;   // toạ độ trong khung, không phụ thuộc vị trí cuộn
                    }
                    function laKhoiGian(el) {   // khối kéo giãn được: không phải ô nhập/nút/ảnh/bảng Kendo, hiển thị dạng khối, đủ lớn, không nằm trong lưới/popup
                        if (!el || el === sec) return false;
                        var lop = el.getAttribute("class") || "";
                        if ( KHOI_NGUYEN.test(el.tagName) || (/\bk-(grid|treelist|widget)\b/.test(lop) && !/\bk-(diagram|chart)\b/.test(lop))) return false;   // sơ đồ/biểu đồ Kendo kéo được (gọi kendo.resize)
                        if (!/^(block|flex|grid|flow-root|list-item)$/.test(getComputedStyle(el).display) || el.offsetHeight < 16 || el.offsetWidth < 120) return false;
                        return !$(el).parents(SKIP_PARENTS).length;
                    }
                    function canDay(dich) {
                        if (!sec || sec.hasAttribute("data-fit-nodaycan")) return;
                        /* 06/12/2026: trang chủ (#sbDashboard): điện thoại do hook sbGianLuoiTrangChu (site.js) chỉnh đệm dưới → bỏ qua; máy tính hook không chạy → canDay chỉnh (trước bỏ qua cả hai khổ → 1280px cách 56px) */
                        if (sec.id === "sbDashboard" && window.matchMedia("(max-width: 767.98px)").matches) return;
                        var ft = document.querySelector(".main-footer"); if (!ft) return;
                        var cf = getComputedStyle(ft); if (cf.display === "none" || cf.position !== "fixed") return;
                        var T = ft.getBoundingClientRect().top - KHOANG_DAY;
                        // lệch = T − đáy nhìn thấy khi cuộn hết khung (dương: cần đưa xuống; âm: cần đưa lên)
                        function lech() {
                            var vb = dayNhinThay(); if (!vb) return null;
                            return Math.round(T - (sec.getBoundingClientRect().top + vb - Math.max(0, sec.scrollHeight - sec.clientHeight)));
                        }
                        function datPb(v) { sec.style.setProperty("padding-bottom", Math.max(0, Math.min(200, Math.round(v))) + "px", "important"); sec.__hnPbDat = true; }
                        function doiBang(d) {   // kéo/thu bảng lấp đầy d px (không dưới 413/443); trả số px thực đổi
                            var thuc = 0;
                            dich.forEach(function (el) {
                                var laBang = /k-grid|k-treelist/.test(el.className), coDong = laBang && !!el.querySelector("tbody tr[data-uid]");
                                var bu0 = el.__hnBu || 0, dd = Math.max(-1500 - bu0, Math.min(1500 - bu0, d));   // phần bù luôn trong ±1500px
                                var cu = el.offsetHeight, h = Math.max(laBang ? (coDong ? MIN_GRID : MIN_FILL) : MIN_FILL, cu + dd);
                                if (Math.abs(h - cu) > 1) {
                                    var stCu = el.style.height, mhCu = el.style.getPropertyValue("min-height"), mhUt = el.style.getPropertyPriority("min-height");
                                    $(el).outerHeight(h);
                                    if (laBang) el.style.setProperty("min-height", el.style.height, "important");
                                    var that = el.offsetHeight - cu;   // CSS có thể chặn (max-height…) → chỉ ghi phần đổi THỰC
                                    if (Math.abs(that) < 1) { el.style.height = stCu; el.style.setProperty("min-height", mhCu, mhUt); return; }
                                    el.__hnBu = Math.max(-1500, Math.min(1500, (el.__hnBu || 0) + that));
                                    resizeWidget(el); thuc = that;
                                }
                            });
                            return thuc;
                        }
                        /* 06/12/2026: phần tử đã giãn lần trước nay KHÔNG còn đứng cuối (vd trang chủ: thanh tab bị giãn lúc ô bên dưới chưa hiện, sau đó tab Điều hành hiện
                           → thanh tab cao 644px, tab nằm giữa màn) hoặc đã ẩn → trả lại chiều cao gốc trước khi đo */
                        var gc = gianEl || sec.__hnGEl;
                        if (gc && gc.__hnGian) {
                            var conSau = !gc.isConnected || !gc.offsetParent;
                            for (var u2 = gc; !conSau && u2 && u2 !== sec; u2 = u2.parentElement)
                                for (var s2 = u2.nextElementSibling; s2; s2 = s2.nextElementSibling) { var c2 = getComputedStyle(s2); if (s2.offsetHeight > 0 && c2.position !== "absolute" && c2.position !== "fixed") { conSau = true; break; } }
                            if (conSau) { gc.style.setProperty("min-height", gc.__hnMh != null ? gc.__hnMh : ""); gc.__hnGian = 0; sec.__hnGEl = null; gianEl = null; }
                        }
                        for (var lan = 0; lan < 6; lan++) {
                            var d = lech(); if (d == null || Math.abs(d) <= 1) return;
                            var pb = parseFloat(getComputedStyle(sec).paddingBottom) || 0, cuon = sec.scrollHeight - sec.clientHeight > 1;
                            if (d > 0 && cuon && pb > 0.5) { datPb(pb - d); continue; }          // khung cuộn, còn đệm đáy thừa → bớt đệm
                            if (dich.length) {                                                  // thử kéo/thu bảng; không làm đáy dịch chuyển thì hoàn tác
                                var t = doiBang(d);
                                if (t) { var d2 = lech(); if (d2 != null && Math.abs(d2) < Math.abs(d) - 0.5) continue; doiBang(-t); }   // chỉ giữ khi đáy TỐT HƠN, không thì hoàn tác
                            }
                            var them = sec.__hnThem || 0, secDay = sec.getBoundingClientRect().bottom;
                            // khoảng trống (lề/đệm khung bọc) dài hơn chỗ còn lại → kéo khung trang xuống dưới chân trang cố định (phần trống nằm khuất sau chân trang)
                            var keo = d > 0 ? Math.min(d, Math.floor(window.innerHeight - secDay)) : Math.max(d, -them);
                            if (keo && Math.abs(keo) >= 1 && (d > 0 ? cuon : true)) {   // chỉ khi khung đang cuộn (kéo dài mới đưa được đáy xuống)
                                var hSec = sec.style.height;
                                sec.__hnThem = them + keo; sec.style.height = (parseFloat(getComputedStyle(sec).height) + keo) + "px";
                                var d4 = lech(); if (d4 != null && Math.abs(d4) < Math.abs(d) - 0.5) continue;
                                sec.__hnThem = them; sec.style.height = hSec;   // không tác dụng → hoàn tác
                            }
                            // trang ngắn, không bảng lấp đầy: kéo giãn THÀNH PHẦN CUỐI (khối: thẻ, danh sách, ô «Không có dữ liệu»…) tới vạch; đã giãn mà nội dung quá thấp → thu lại trước
                            var gEl = cuoiEl;
                            for (var up = cuoiEl; up && up !== sec; up = up.parentElement) {   // thẻ bọc gần nhất (có nền/viền) đứng cuối → kéo thẻ (vd thẻ danh sách rỗng «Không có dữ liệu»)
                                if (up !== cuoiEl && coHop(getComputedStyle(up)) && laKhoiGian(up)) { gEl = up; break; }
                                var sauCo = false;
                                for (var sb = up.nextElementSibling; sb; sb = sb.nextElementSibling) { var sbs = getComputedStyle(sb); if (sb.offsetHeight > 0 && sbs.position !== "absolute" && sbs.position !== "fixed") { sauCo = true; break; } }
                                if (sauCo) break;
                            }
                            if (gEl === cuoiEl && !laKhoiGian(gEl)) gEl = null;
                            if (gEl && !cuon && (d > 0 || (gEl.__hnGian || 0) > 0)) {
                                var gCu = gEl.__hnGian || 0, gMoi = Math.max(0, gCu + d), hCu = gEl.offsetHeight;
                                if (Math.abs(gMoi - gCu) >= 1) {
                                    var mhGoc = gEl.__hnMh != null ? gEl.__hnMh : (gEl.__hnMh = gEl.style.getPropertyValue("min-height") || "");
                                    if (gianEl && gianEl !== gEl && gianEl.__hnGian) { gianEl.style.setProperty("min-height", gianEl.__hnMh != null ? gianEl.__hnMh : ""); gianEl.__hnGian = 0; }   // đổi phần tử giãn → trả phần tử cũ
                                    if (gMoi) gEl.style.setProperty("min-height", (hCu + gMoi - gCu) + "px", "important"); else gEl.style.setProperty("min-height", mhGoc);
                                    gEl.__hnGian = gMoi; sec.__hnGEl = gMoi ? gEl : null; gianEl = gMoi ? gEl : null;
                                    if (window.kendo && /\bk-(diagram|chart)\b/.test(gEl.getAttribute("class") || "")) try { kendo.resize($(gEl)); } catch (e) { }
                                    var d3 = lech(); if (d3 != null && Math.abs(d3) < Math.abs(d) - 0.5) continue;
                                    gEl.style.setProperty("min-height", mhGoc); gEl.__hnGian = gCu;   // không tác dụng (khung cha cố định…) → hoàn tác
                                }
                            }
                            if (d < 0) { datPb(pb - d); continue; }                             // nội dung quá thấp (sát/dưới chân trang) → thêm đệm đáy, khung cuộn lên
                            return;
                        }
                    }

                    /* 06/12/2026: hai bảng lấp đầy đứng cạnh nhau (vd /NhanSuDuAn: Nhân sự | Công việc) — canDay đưa đáy CHUNG về 26px theo cột thấp nhất,
                       cột còn lại dừng sớm (77px). Kéo bảng thấp hơn tới bằng đáy bảng cao hơn khi hai bảng chồng nhau theo chiều dọc và
                       không chồng theo chiều ngang; chỉ giữ khi đáy nhìn thấy của trang không đổi. */
                    function canCot(dich) {
                        if (!sec || dich.length < 2) return;
                        var hop = dich.map(function (el) { return { el: el, r: el.getBoundingClientRect() }; });
                        hop.forEach(function (a) {
                            var cao = null;
                            hop.forEach(function (b) {
                                if (a === b) return;
                                var canh = a.r.right <= b.r.left + 1 || b.r.right <= a.r.left + 1, chungDoc = a.r.top < b.r.bottom && b.r.top < a.r.bottom;
                                if (canh && chungDoc && b.r.bottom > a.r.bottom + 1 && (!cao || b.r.bottom > cao)) cao = b.r.bottom;
                            });
                            if (!cao) return;
                            var day0 = dayNhinThay(), cu = a.el.offsetHeight, st = a.el.style.height, mh = a.el.style.getPropertyValue("min-height"), mhUt = a.el.style.getPropertyPriority("min-height");
                            var laBang = /k-grid|k-treelist/.test(a.el.className);
                            $(a.el).outerHeight(cu + Math.round(cao - a.r.bottom));
                            if (laBang) a.el.style.setProperty("min-height", a.el.style.height, "important");
                            if (Math.abs(dayNhinThay() - day0) > 1) { a.el.style.height = st; a.el.style.setProperty("min-height", mh, mhUt); return; }   // đẩy đáy trang → hoàn tác
                            a.el.__hnBu = Math.max(-1500, Math.min(1500, (a.el.__hnBu || 0) + (a.el.offsetHeight - cu)));
                            resizeWidget(a.el);
                        });
                    }

                    function resizeWidget(el) {
                        var w = window.kendo && kendo.widgetInstance ? kendo.widgetInstance($(el)) : null;
                        if (w && typeof w.resize === "function") w.resize();
                        else if (window.kendo && kendo.resize) kendo.resize($(el));
                    }

                    function fit() {
                        if (busy) return;
                        sec = getSection();
                        if (!sec) return;

                        if (sec.getAttribute("data-fit") === "off" || isMobile()) { disable(); return; }
                        /* 16/12/2026 (chủ dự án: QLCV khổ hẹp «giao diện xấu»): khối phía trên khung (vd «Việc của tôi còn») cao → phần màn còn lại
                           cho khung < 413px; khung thành ô cuộn nhỏ, cuộn một chút là thanh tab + bộ lọc khuất dưới khối trên, chỉ còn bảng trống.
                           Khi đó KHÔNG lấp đầy — cả trang cuộn tự nhiên (cùng nguyên tắc isMobile). Tính theo vị trí trong trang, không theo vị trí cuộn. */
                        var conLai = window.innerHeight - (sec.getBoundingClientRect().top + (window.scrollY || 0)) - 26;
                        if (conLai < MIN_FILL) { disable(); return; }
                        /* 17/12/2026 (thử lại): khối trên đã gọn (còn 419px ≥ 413) nhưng khung vẫn không chứa nổi «phần trên bảng trong khung
                           (thanh tab, ô tìm, lọc ngày) + bảng tối thiểu 413px» → vẫn cuộn bên trong, tab / ô tìm khuất. Bảng không đặt vừa ở mức
                           tối thiểu trong phần màn còn lại thì cũng không lấp đầy (trang cuộn tự nhiên). */
                        var dichKiem = getFillTargets();
                        if (dichKiem.some(function (el) { return offsetInSection(el, "top") + MIN_FILL > conLai; })) { disable(); return; }
                        /* Tab không có bảng để lấp đầy (vd «Xử lý nhanh» QLCV — danh sách tự vẽ, dữ liệu về sau khi fit() đã chạy): khung cố định
                           chỉ tạo ô cuộn bên trong → màn thấp (phần còn lại < 600px) thì để trang cuộn. Màn cao giữ nguyên như cũ. */
                        if (!dichKiem.length && conLai < 600) { disable(); return; }

                        busy = true;
                        try {
                            html.setAttribute("data-fit-content", "");
                            getFillTargets().forEach(boLeCuoi);   // 06/12/2026: bỏ lề dưới thừa của bảng đứng cuối trong thẻ bọc

                            // 1) Chiều cao section: tới cách đáy màn hình ≥ gap
                            var leDuoi0 = null;
                            var gapAttr = parseFloat(sec.getAttribute("data-fit-gap"));
                            var gap = isNaN(gapAttr) ? DEFAULT_GAP : gapAttr;
                            var footer = document.querySelector(".main-footer");
                            if (footer && getComputedStyle(footer).display !== "none") {
                                /* 06/12/2026 (chủ dự án: «cho lấp đầy nhưng có khoảng cách 26px»): đáy bảng lấp đầy cách mép trên chân trang ĐÚNG KHOANG_DAY px.
                                   Trước: khung dừng trên chân trang 4px + đệm dưới khung 31px + lề dưới lưới 26px → hở ~61px. Nay khung kéo xuống để
                                   phần đệm dưới / lề dưới cuối (vùng trống) nằm dưới chân trang cố định. */
                                var padB0 = parseFloat(getComputedStyle(sec).paddingBottom) || 0, leDuoi = 0; leDuoi0 = 0;
                                getFillTargets().forEach(function (el) { leDuoi = Math.max(leDuoi, leCuoi(el)); });
                                gap = Math.max(gap, 0, Math.min(footer.offsetHeight + 4, footer.offsetHeight + KHOANG_DAY - padB0 - leDuoi));
                            }
                            var secH = Math.max(MIN_SECTION, Math.floor(window.innerHeight - sec.getBoundingClientRect().top - gap)) + (sec.__hnThem || 0);   // 06/12: + phần kéo dài của canDay()
                            /* 06/12/2026: khung trang có thể là box-sizing:content-box (đệm trên/dưới cộng thêm vào height) → trước khung dài hơn secH ~53px,
                               đáy bảng nằm DƯỚI thanh chân trang cố định (chủ dự án: «mép bảng sát đáy màn hình quá»). Đặt height theo đúng hộp. */
                            var csSec = getComputedStyle(sec), boSec = csSec.boxSizing === "border-box" ? 0 :
                                (parseFloat(csSec.paddingTop) || 0) + (parseFloat(csSec.paddingBottom) || 0) + (parseFloat(csSec.borderTopWidth) || 0) + (parseFloat(csSec.borderBottomWidth) || 0);
                            if (Math.abs(sec.offsetHeight - secH) > 1) sec.style.height = Math.max(0, secH - boSec) + "px";
                            sec.style.minHeight = "0px";   /* 06/12: mobile.css ép min-height: calc(100vh − 57px) → khung kéo tới đáy màn, nằm DƯỚI chân trang cố định */

                            // 2) Grid lấp đầy phần còn lại (tính theo nội dung section, không phụ thuộc vị trí cuộn)
                            var padB = parseFloat(getComputedStyle(sec).paddingBottom) || 0;
                            // 03/12/2026: bỏ giới hạn cũ của các cột đứng cạnh trước khi tính lại
                            Array.prototype.forEach.call(sec.querySelectorAll("[data-fit-cap]"), function (c) { c.style.maxHeight = ""; c.style.overflowY = ""; c.removeAttribute("data-fit-cap"); });
                            var dich = getFillTargets();
                            dich.forEach(function (el) {
                                var laBang = /k-grid|k-treelist/.test(el.className), coDong = laBang && !!el.querySelector("tbody tr[data-uid]");   // 04/12: bảng rỗng vẫn LẤP ĐẦY màn (chủ dự án), tối thiểu 200px (đủ hiện «Không có dữ liệu»; màn thấp trước còn 2px), không ép 443px
                                var h = Math.max(laBang ? (coDong ? MIN_GRID : MIN_FILL) : MIN_FILL,   /* 06/12: bảng rỗng cũng tối thiểu 413px (chủ dự án: «dù có dữ liệu hay không»), còn trống thì lấp đầy */
                                     Math.floor(sec.clientHeight - padB - offsetInSection(el, "top") - spaceBelow(el) - (leDuoi0 == null ? 2 : 0)) + Math.max(-1500, Math.min(1500, el.__hnBu || 0)));   /* 06/12: + phần bù của canDay() (đáy nhìn thấy cách chân trang 26px) */   /* 06/12: khung đã chừa đúng 26px dưới chân trang → không bớt thêm 2px */
                                if (Math.abs(el.offsetHeight - h) > 1) {
                                    $(el).outerHeight(h);   // 03/12/2026: tổng chiều cao (kể cả padding/viền) = h — lưới có padding-bottom (vd 61px) trước bị dư
                                    if (laBang) el.style.setProperty("min-height", el.style.height, "important");   // 04/12: dạng thẻ điện thoại (theme ép height:auto!important) vẫn lấp đầy

                                    resizeWidget(el);
                                }
                            });
                            // 03/12/2026: cột ĐỨNG CẠNH lưới (cây, danh sách, thẻ bên…) cao hơn lưới → giới hạn bằng đáy khối chứa lưới, cuộn bên trong
                            // (trước đây cột cạnh đẩy trang tràn dù lưới đã vừa màn hình). Chỉ khi section đang tràn.
                            if (dich.length && sec.scrollHeight > sec.clientHeight + 2) dich.forEach(function (el) {
                                var node = el;
                                while (node && node !== sec) {
                                    var cha = node.parentElement; if (!cha) break;
                                    // đáy cho phép ở cấp này = đáy vùng nhìn của section − đệm − khoảng bao dưới của node (không dùng đáy node: node có thể bị hàng kéo giãn)
                                    var lim = Math.max(sec.getBoundingClientRect().bottom - padB - spaceBelow(node), el.getBoundingClientRect().bottom);   // 04/12/2026: không thấp hơn đáy bảng (bảng ≥443px) → cột cây/danh sách cạnh bảng cao bằng bảng, không bị cắt theo đáy màn
                                    Array.prototype.forEach.call(cha.children, function (sib) {
                                        if (sib === node || /^(SCRIPT|STYLE|TEMPLATE)$/.test(sib.tagName)) return;
                                        var ss = getComputedStyle(sib); if (ss.display === "none" || ss.position === "absolute" || ss.position === "fixed") return;
                                        var b = sib.getBoundingClientRect();
                                        if (b.top >= lim - 2 || b.bottom <= lim + 2 || b.height < 40) return;   // không đứng cạnh / không vượt đáy
                                        if (sib.querySelector(".k-grid, .k-treelist")) return;   // 04/12/2026: cột chứa BẢNG không giới hạn (bảng ≥443px bị cắt còn 413px, vd NhanSuDuAn) — trang cuộn
                                        sib.setAttribute("data-fit-cap", "");
                                        sib.style.maxHeight = Math.max(MIN_FILL, Math.floor(lim - b.top)) + "px";
                                        sib.style.overflowY = "auto";
                                    });
                                    if (cha === sec) break;
                                    node = cha;
                                }
                            });
                            canDay(dich);   // 06/12/2026: hiệu chỉnh theo đáy NHÌN THẤY của thành phần cuối → cách chân trang đúng KHOANG_DAY
                            canCot(dich);   // 06/12/2026: bảng lấp đầy đứng CẠNH bảng khác (2 cột) → kéo bằng đáy cột cao hơn
                        } finally {
                            busy = false;
                            tFit = Date.now();   // mốc thời gian fit() vừa đổi layout
                        }
                    }

                    function refresh(delay) {
                        clearTimeout(timer);
                        timer = setTimeout(fit, delay == null ? 60 : delay);
                    }

                    $(function () {
                        sec = getSection();
                        if (!sec) return;
                        window.scrollTo(0, 0);
                        fit();

                        $(window).on("resize.hnfit orientationchange.hnfit", function () { refresh(150); });
                        // Thu/mở menu trái (AdminLTE), đổi tab Bootstrap, mở/đóng collapse
                        $(document).on("collapsed.lte.pushmenu.hnfit shown.lte.pushmenu.hnfit", function () { refresh(350); });
                        $(document).on("shown.bs.tab.hnfit shown.bs.collapse.hnfit hidden.bs.collapse.hnfit", function () { refresh(); });
                        // Sau khi trang tải xong font/ảnh (chiều cao phần trên grid có thể đổi)
                        $(window).on("load.hnfit", function () {
                            refresh();
                            /* 06/12/2026: nội dung còn dịch trong ~1–3 s sau load (biểu đồ vẽ xong, dữ liệu fetch về) mà khối con trực tiếp không đổi cỡ
                               → ResizeObserver không báo, đáy lệch 26→34px (vd /ThongKeKetQuaCongViecDuan). Kiểm lại 2 lần; fit chỉ đổi khi lệch > 1px. */
                            setTimeout(function () { refresh(0); }, 1200);
                            setTimeout(function () { refresh(0); }, 3000);
                        });

                        // Nội dung phía trên grid đổi chiều cao (bộ lọc xuống dòng, thông báo hiện/ẩn...)
                        if (window.ResizeObserver) {
                            // Bỏ qua các lần ResizeObserver kích hoạt DO CHÍNH fit() vừa đổi chiều cao
                            // (nếu không sẽ thành vòng lặp: fit -> đổi cao -> observer -> fit -> ... gây giật/chớp,
                            //  và làm dropdown Kendo đang mở bị đóng). Thay đổi thật của người dùng sau 300ms vẫn chạy.
                            var ro = new ResizeObserver(function () {
                                if (busy) return;
                                // 03/12/2026: đổi chiều cao NGAY sau fit (vd thanh công cụ chèn muộn trên lưới) trước đây bị BỎ → trang dư/thiếu.
                                // Nay hoãn tới hết 300ms rồi fit lại; fit chỉ đổi khi lệch > 1px nên không thành vòng lặp.
                                var d = Date.now() - tFit;
                                refresh(d < 300 ? 320 - d : 60);
                            });
                            Array.prototype.forEach.call(sec.children, function (c) { ro.observe(c); });
                        }
                    });

                    window.HnFitContent = { refresh: refresh, fit: fit, disable: disable };
                    // 04/12/2026: bảng được lấp đầy lúc CÒN RỖNG (chưa ép 443px) rồi khoá chiều cao → dữ liệu về không có gì gọi fit lại,
                    // bảng nhiều dòng kẹt thấp (vd Kế toán › Tạm ứng 285px). Mỗi lần lưới Kendo vẽ lại dữ liệu → fit lại.
                    if (window.kendo && kendo.ui && kendo.ui.Grid && !kendo.ui.Grid.fn.__hnFitRefresh) {
                        kendo.ui.Grid.fn.__hnFitRefresh = true;
                        var gocRefresh = kendo.ui.Grid.fn.refresh;
                        kendo.ui.Grid.fn.refresh = function () { var kq = gocRefresh.apply(this, arguments); if (sec && !this.wrapper.closest(".k-window, .modal").length) refresh(120); return kq; };
                    }
                })(window, document, jQuery);

                /* =====================================================================
                   Ghim CỬA SỔ về đỉnh (chống "cuốn lên che header")
                   Layout SmartBee: html/body/.content-wrapper đều overflow:hidden — mọi cuộn
                   xảy ra BÊN TRONG (grid Kendo, hoặc .content-wrapper khi fit tắt), nên
                   window.scrollY phải luôn = 0. Nhưng vì .content-wrapper là overflow:hidden
                   (không phải scroll container), khi focus/scrollIntoView vào một phần tử bị
                   khuất (mở popup/drawer làm body cao hơn viewport, widget tự focus...),
                   trình duyệt cuộn CẢ documentElement -> .main-header (position:relative) bị
                   đẩy khỏi màn hình. Guard dưới đây ghim window về 0 khi layout đang khóa cuộn.
                   ===================================================================== */
                (function (window, document) {
                    "use strict";
                    function winLocked() {
                        try {
                            return getComputedStyle(document.documentElement).overflowY === "hidden"
                                || getComputedStyle(document.body).overflowY === "hidden";
                        } catch (e) { return false; }
                    }
                    function pin() {
                        var y = window.pageYOffset || document.documentElement.scrollTop || 0;
                        if (y && winLocked()) window.scrollTo(0, 0);
                    }
                    // (Đã bỏ listener "scroll" liên tục: trên mobile thanh địa chỉ ẩn/hiện khi cuộn
                    //  phát sinh scroll -> pin reset window -> GIẬT/CHỚP. Gốc "cuốn header" đã vá ở #sbApprovalMenu.)
                    // focus() có thể cuộn TRƯỚC khi sự kiện scroll vẽ kịp -> chốt ở frame kế (không gây giật khi cuộn tay)
                    document.addEventListener("focusin", function () {
                        (window.requestAnimationFrame || window.setTimeout)(pin);
                    }, true);
                    window.HnPinTop = pin;
                })(window, document);

                /* =====================================================================
                   Biểu tượng tiêu đề popup Kendo (k-window / k-dialog) – dùng chung mọi view
                   Đọc chữ của tiêu đề → gắn data-hn-icon; icon do hn-shared.css vẽ (Font Awesome 5).
                   Tự cập nhật khi popup mới mở hoặc tiêu đề đổi (window.title("...")).
                   ===================================================================== */
                (function (window, document, $) {
                    "use strict";

                    // Thứ tự quan trọng: khớp mục đầu tiên
                    var RULES = [
                        ["add",      /(^|\s)(thêm|tạo mới|tạo|bổ sung)(\s|$)/],
                        ["edit",     /(^|\s)(sửa|cập nhật|chỉnh|điều chỉnh)(\s|$)/],
                        ["delete",   /(^|\s)(xóa|xoá|hủy|huỷ)(\s|$)/],
                        ["approve",  /(^|\s)(duyệt|phê duyệt|xác nhận)(\s|$)/],
                        ["export",   /(^|\s)(xuất|tải xuống|tải về|export)(\s|$)/],
                        ["import",   /(^|\s)(nhập|import|tải lên)(\s|$)/],
                        ["print",    /(^|\s)(in|bản in|xem in)(\s|$)/],
                        ["search",   /(^|\s)(tìm|tìm kiếm|lọc|tra cứu)(\s|$)/],
                        ["copy",     /(^|\s)(sao chép|nhân bản|copy)(\s|$)/],
                        ["settings", /(^|\s)(cấu hình|thiết lập|cài đặt|tùy chỉnh)(\s|$)/],
                        ["view",     /(^|\s)(xem|chi tiết|thông tin)(\s|$)/],
                        ["user",     /(^|\s)(nhân sự|nhân viên|người dùng|tài khoản|phân quyền)(\s|$)/],
                        ["list",     /(^|\s)(danh sách|chọn)(\s|$)/]
                    ];
                    var TITLE_SEL = ".k-window-title, .k-dialog-title";

                    function iconFor(text) {
                        var t = (" " + (text || "").toLowerCase().replace(/\s+/g, " ").trim() + " ");
                        for (var i = 0; i < RULES.length; i++) if (RULES[i][1].test(t)) return RULES[i][0];
                        return "";
                    }

                    function tag(el) {
                        var icon = iconFor(el.textContent);
                        if (icon) el.setAttribute("data-hn-icon", icon);
                        else el.removeAttribute("data-hn-icon");
                    }

                    function tagAll(root) {
                        $(root || document).find(TITLE_SEL).each(function () { tag(this); });
                    }

                    var pending = false;
                    function schedule() {
                        if (pending) return;
                        pending = true;
                        (window.requestAnimationFrame || setTimeout)(function () { pending = false; tagAll(document.body); });
                    }

                    $(function () {
                        tagAll(document.body);
                        if (!window.MutationObserver) return;
                        new MutationObserver(function (list) {
                            for (var i = 0; i < list.length; i++) {
                                var n = list[i].target;
                                var el = n.nodeType === 1 ? n : n.parentNode;
                                if (!el) continue;
                                // Popup mới thêm vào body, hoặc chữ trong thanh tiêu đề đổi
                                if ((el === document.body && list[i].addedNodes.length) ||
                                    (el.closest && el.closest(".k-window-titlebar, .k-dialog-titlebar"))) {
                                    schedule();
                                    return;
                                }
                            }
                        }).observe(document.body, { childList: true, subtree: true, characterData: true });
                    });

                    window.HnWindowIcon = { refresh: function () { tagAll(document.body); }, iconFor: iconFor };
                })(window, document, jQuery);

                /* =====================================================================
                   HnNavScroll – thanh tab cuộn ngang có nút lùi ‹ / tới › (dùng chung)
                   · Áp dụng cho ul.nav.flex-nowrap (trừ navbar, sidebar, treeview, flex-column)
                     và [data-nav-scroll-target]; nạp bằng AJAX cũng tự nhận.
                   · CHỈ KHI các tab tràn khỏi khung chứa (có thanh cuộn) mới GẮN khung bọc
                     <div data-nav-scroll> + 2 nút vào DOM; hết tràn → GỠ ra, trả ul về nguyên trạng.
                   · Đo bằng vị trí tab đầu/cuối (không dùng scrollWidth) để không bị phần tử
                     định vị tuyệt đối (mũi nhọn tab active, tooltip…) làm sai.
                   · Khi đã gắn: ẩn thanh cuộn (hn-shared.css mục 3a), bấm nút cuộn ~70% bề rộng,
                     lăn chuột dọc → cuộn ngang, bấm tab → cuộn tab vào vùng nhìn thấy.
                   · Tắt: <ul data-nav-scroll="off">. Đo lại thủ công: HnNavScroll.refresh().
                   ===================================================================== */
                (function (window, document, $) {
                    "use strict";

                    var SEL = "ul.nav.flex-nowrap:not(.flex-column):not(.navbar-nav):not(.nav-sidebar):not(.nav-treeview), [data-nav-scroll-target]";
                    var EDGE = 40; // chừa chỗ cho nút khi cuộn tab vào vùng nhìn thấy

                    function makeBtn(dir) {
                        var b = document.createElement("button");
                        b.type = "button";
                        b.className = "btn btn-light btn-sm rounded-circle border shadow-sm";
                        b.setAttribute("data-nav-scroll-btn", dir);
                        b.setAttribute("tabindex", "-1");
                        b.setAttribute("aria-label", dir === "prev" ? "Lùi – xem các tab bên trái" : "Tới – xem các tab bên phải");
                        b.innerHTML = '<i class="fas fa-chevron-' + (dir === "prev" ? "left" : "right") + '" aria-hidden="true"></i>';
                        return b;
                    }

                    function items(ul) {
                        return $(ul).children(".nav-item, .nav-link").filter(":visible");
                    }

                    // Có tràn khung chứa không? So bề rộng thật của dãy tab với bề rộng nội dung "tự nhiên" của ul
                    // (bề rộng ul trừ padding gốc – không tính 40px chừa cho nút khi đã gắn).
                    function overflows(ul, st) {
                        if (!ul.clientWidth) return false;
                        var list = items(ul);
                        if (!list.length) return false;
                        var first = list[0].getBoundingClientRect();
                        var last = list[list.length - 1].getBoundingClientRect();
                        var span = last.right - first.left;
                        var avail = ul.clientWidth - st.padL - st.padR;
                        return span - avail > 1;
                    }

                    function setEdges(st) {
                        if (!st.wrap) return;
                        var ul = st.ul;
                        var max = ul.scrollWidth - ul.clientWidth;
                        var x = Math.abs(ul.scrollLeft);
                        var canPrev = x > 1;
                        var canNext = x < max - 1;
                        st.wrap.toggleAttribute("data-can-prev", canPrev);
                        st.wrap.toggleAttribute("data-can-next", canNext);
                        st.prev.disabled = !canPrev;
                        st.next.disabled = !canNext;
                    }

                    function reveal(ul, item, smooth) {
                        if (!item) return;
                        var left = item.offsetLeft - ul.offsetLeft;
                        var right = left + item.offsetWidth;
                        var view = ul.scrollLeft;
                        var target = null;
                        if (left - EDGE < view) target = left - EDGE;
                        else if (right + EDGE > view + ul.clientWidth) target = right + EDGE - ul.clientWidth;
                        if (target !== null) ul.scrollTo({ left: Math.max(0, target), behavior: smooth ? "smooth" : "auto" });
                    }

                    // Gắn khung bọc + 2 nút (chỉ gọi khi đang tràn)
                    function attach(st) {
                        if (st.wrap) return;
                        var ul = st.ul;
                        var wrap = document.createElement("div");
                        wrap.setAttribute("data-nav-scroll", "");
                        wrap.setAttribute("data-overflow", "");
                        wrap.style.margin = st.margin; // lề ngoài của ul chuyển sang khung bọc
                        st.prev = makeBtn("prev");
                        st.next = makeBtn("next");
                        ul.parentNode.insertBefore(wrap, ul);
                        wrap.appendChild(st.prev);
                        wrap.appendChild(ul);
                        wrap.appendChild(st.next);
                        st.wrap = wrap;

                        $(wrap).on("click.hnNavScroll", "[data-nav-scroll-btn]", function () {
                            var dir = this.getAttribute("data-nav-scroll-btn") === "prev" ? -1 : 1;
                            ul.scrollBy({ left: dir * Math.max(120, ul.clientWidth * 0.7), behavior: "smooth" });
                        });

                        reveal(ul, $(ul).find(".nav-link.active").closest(".nav-item")[0], false);
                        setEdges(st);
                    }

                    // Gỡ khung bọc + 2 nút, trả ul về chỗ cũ
                    function detach(st) {
                        if (!st.wrap) return;
                        var wrap = st.wrap;
                        $(wrap).off(".hnNavScroll");
                        st.ul.scrollLeft = 0;
                        wrap.parentNode.insertBefore(st.ul, wrap);
                        wrap.parentNode.removeChild(wrap);
                        st.wrap = st.prev = st.next = null;
                    }

                    function measure(st) {
                        if (!document.body.contains(st.ul)) return;
                        if (overflows(st.ul, st)) attach(st);
                        else detach(st);
                        setEdges(st);
                    }

                    function init(ul) {
                        if (ul.hnNavScroll || ul.getAttribute("data-nav-scroll") === "off") return;

                        var cs = window.getComputedStyle(ul);
                        var st = {
                            ul: ul,
                            wrap: null,
                            prev: null,
                            next: null,
                            padL: parseFloat(cs.paddingLeft) || 0,
                            padR: parseFloat(cs.paddingRight) || 0,
                            margin: cs.marginTop + " " + cs.marginRight + " " + cs.marginBottom + " " + cs.marginLeft,
                        };
                        ul.hnNavScroll = st;

                        var raf = 0;
                        function schedule() {
                            if (raf) return;
                            raf = requestAnimationFrame(function () {
                                raf = 0;
                                measure(st);
                            });
                        }
                        st.schedule = schedule;

                        // Cuộn → chỉ cập nhật trạng thái nút (không đo lại để không cắt hiệu ứng cuộn mượt)
                        ul.addEventListener(
                            "scroll",
                            function () {
                                setEdges(st);
                            },
                            { passive: true },
                        );

                        // Lăn chuột dọc → cuộn ngang, chỉ khi đã gắn nút (đang tràn)
                        ul.addEventListener(
                            "wheel",
                            function (e) {
                                if (!st.wrap || Math.abs(e.deltaX) > Math.abs(e.deltaY)) return;
                                ul.scrollLeft += e.deltaY;
                                e.preventDefault();
                            },
                            { passive: false },
                        );

                        $(ul).on("click.hnNavScroll", ".nav-link", function () {
                            if (st.wrap) reveal(ul, $(this).closest(".nav-item")[0] || this, true);
                        });

                        // Đo lại khi ul đổi bề rộng (border-box không đổi khi gắn/gỡ nút → không lặp)
                        // hoặc nội dung tab đổi (số đếm, chữ, thêm/bớt tab)
                        if (window.ResizeObserver) new ResizeObserver(schedule).observe(ul, { box: "border-box" });
                        if (window.MutationObserver) new MutationObserver(schedule).observe(ul, { childList: true, subtree: true, characterData: true });
                        // 12/12/2026: thanh tab trong popup bị thay nội dung → tự gỡ khi ul không còn trên trang (trước đây dồn mỗi lần mở popup)
                        var onRs = function () { if (!ul.isConnected) { $(window).off("resize", onRs); return; } schedule(); };
                        $(window).on("resize", onRs);
                        if (document.fonts && document.fonts.ready) document.fonts.ready.then(schedule);

                        measure(st);
                    }

                    function scan(root) {
                        $(root || document)
                            .find(SEL)
                            .addBack(SEL)
                            .each(function () {
                                init(this);
                            });
                    }

                    function refresh() {
                        scan(document);
                        $(SEL).each(function () {
                            if (this.hnNavScroll) measure(this.hnNavScroll);
                        });
                    }

                    var pending = false;
                    function later() {
                        if (pending) return;
                        pending = true;
                        setTimeout(function () {
                            pending = false;
                            scan(document.body);
                        }, 50);
                    }

                    $(function () {
                        scan(document);
                        if (!window.MutationObserver) return;
                        new MutationObserver(function (list) {
                            for (var i = 0; i < list.length; i++) {
                                var nodes = list[i].addedNodes;
                                for (var j = 0; j < nodes.length; j++) {
                                    var n = nodes[j];
                                    if (n.nodeType === 1 && !n.hasAttribute("data-nav-scroll") && !n.hasAttribute("data-nav-scroll-btn")) {
                                        later();
                                        return;
                                    }
                                }
                            }
                        }).observe(document.body, { childList: true, subtree: true });
                    });

                    window.HnNavScroll = { refresh: refresh, init: init };
                })(window, document, jQuery);

        /* =====================================================================
           HnPopupFit – popup vừa màn hình (dùng chung, đi cùng hn-shared.css mục 3f)
           Gắn data-popup vào khung nội dung popup (#modalLoading…):
             data-popup="fit"  → khung cách mép trên & đáy màn hình 31px
             data-popup="tall" → cao hết màn hình, giữ bề rộng; footer cách đáy 31px
             data-popup="full" → phủ kín màn hình; footer (hoặc phần tử cuối) cách đáy 31px
           JS đặt chiều cao bằng style !important (thắng "height:auto !important" của theme,
           trừ thanh tiêu đề Kendo), tự đo lại khi mở popup, đổi cỡ màn hình, nội dung đổi.
           Gọi tay: HnPopupFit.refresh().
           ===================================================================== */
        (function (window, document, $) {
            "use strict";

            var EDGE = 31;

            function setBox(el, h) {
                el.style.setProperty("height", h + "px", "important");
                el.style.setProperty("min-height", h + "px", "important");
                el.style.setProperty("max-height", "none", "important");
            }

            function fit(root) {
                var mode = root.getAttribute("data-popup");
                if (!mode || !root.isConnected || !root.getClientRects().length) return;

                var $root = $(root);
                var $kw = $root.closest(".k-window");
                var $dlg = $root.closest(".modal-dialog");
                var frame = $kw[0] || $dlg[0];
                if (!frame) return;

                var vh = window.innerHeight;
                var frameH = mode === "fit" ? vh - EDGE * 2 : vh;
                var top = mode === "fit" ? EDGE : 0;

                // Khung ngoài
                setBox(frame, frameH);
                if ($kw.length) {
                    frame.style.setProperty("position", "fixed", "important");
                    frame.style.setProperty("top", top + "px", "important");
                    if (mode === "full") {
                        frame.style.setProperty("left", "0", "important");
                        frame.style.setProperty("width", "100vw", "important");
                    }
                } else {
                    frame.style.setProperty("margin-top", top + "px", "important");
                    frame.style.setProperty("margin-bottom", top + "px", "important");
                }

                // Các lớp bên trong = khung − thanh tiêu đề Kendo
                var title = $kw.length ? $kw.children(".k-window-titlebar").outerHeight() || 0 : 0;
                var avail = frameH - title;
                var $layers = $root.add($root.parentsUntil(frame));
                $layers.each(function () {
                    setBox(this, avail);
                    if (this !== root) this.style.setProperty("padding", "0", "important");
                });

                // Chống tràn: đáy popup không được vượt mốc (fit: cách đáy 31px; tall/full: đáy màn hình)
                var limit = mode === "fit" ? vh - EDGE : vh;
                var over = Math.ceil(root.getBoundingClientRect().bottom - limit);
                if (over > 0) {
                    avail -= over;
                    $layers.each(function () {
                        setBox(this, avail);
                    });
                }

                if (window.kendo) kendo.resize($root);
            }

            function refresh() {
                $("[data-popup]").each(function () {
                    fit(this);
                });
            }

            // Gắn theo dõi cho popup mới (mỗi phần tử một lần)
            function watch(root) {
                if (root.hnPopupFit) return;
                root.hnPopupFit = true;
                var raf = 0;
                function schedule() {
                    if (raf) return;
                    raf = requestAnimationFrame(function () {
                        raf = 0;
                        fit(root);
                    });
                }
                schedule();
                // Cửa sổ Kendo có hiệu ứng mở → đo lại vài lần
                setTimeout(schedule, 150);
                setTimeout(schedule, 400);
                var $kw = $(root).closest(".k-window");
                var win = $kw.children(".k-window-content").data("kendoWindow");
                if (win) win.bind("activate", schedule);
                if (window.ResizeObserver) {
                    var ro = new ResizeObserver(schedule);
                    ro.observe($kw[0] || root);
                }
            }

            function scan() {
                $("[data-popup]").each(function () {
                    watch(this);
                });
            }

            $(function () {
                scan();
                $(window).on("resize.hnPopupFit", function () {
                    clearTimeout(window.hnPopupFitTimer);
                    window.hnPopupFitTimer = setTimeout(refresh, 60);
                });
                if (!window.MutationObserver) return;
                var pending = false;
                new MutationObserver(function () {
                    if (pending) return;
                    pending = true;
                    setTimeout(function () {
                        pending = false;
                        scan();
                    }, 30);
                }).observe(document.body, { childList: true, subtree: true });
            });

            window.HnPopupFit = { refresh: refresh, fit: fit };
        })(window, document, jQuery);

    

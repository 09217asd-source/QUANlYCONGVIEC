(function ($) {
	"use strict";
	$(function () {
		var root = document.getElementById("wmRefinedView");
		if (!root || root.dataset.navigationReady) return;
		root.dataset.navigationReady = "true";
		var nav = root.querySelector("#wmSidebarNav");
		var links = Array.prototype.slice.call(nav.querySelectorAll("a[href^='#']"));
		var toggle = root.querySelector("#wmSidebarToggle");
		var storageKey = "workManagement:sidebar:" + (window.__myId || "anonymous");
		function setSidebar(collapsed) {
			/* Thu gọn / mở rộng cây (dạng rail giống các view khác: data-fixed-col="tree|rail") */
			if (collapsed) root.setAttribute("data-sidebar", "collapsed"); else root.removeAttribute("data-sidebar");
			/* 01/12/2026: thu gọn = ẨN HẲN cột trái (không còn dải rail); mở lại bằng nút trên thanh "Chế độ hiển thị" */
			$("#wmSidebarCol").attr("data-fixed-col", "tree").toggleClass("wm-cot-an", collapsed);
			$("#wmTreeHead").removeClass("d-none"); $("#wmTreeBody").toggleClass("d-none", collapsed);   // màn nhỏ (cột xếp dọc): chỉ thu phần cây, giữ tiêu đề + nút mở
			$("#wmTreeRail").addClass("d-none").removeClass("d-flex");
			$("#wmCotTraiNut").attr("aria-pressed", String(!collapsed)).toggleClass("active", !collapsed)
				.attr("title", collapsed ? "Hiện cột trái (cây dự án / người thực hiện)" : "Ẩn cột trái (cây dự án / người thực hiện)");
			if (window.wmSyncLayoutHeight) setTimeout(window.wmSyncLayoutHeight, 30);
			toggle.setAttribute("aria-expanded", String(!collapsed));
			requestAnimationFrame(function () {
				var grid = $("#gridData").data("kendoGrid");
				if (grid) grid.resize(true);
				if (typeof window.resizePhanViecDashboardCharts === "function") window.resizePhanViecDashboardCharts();
			});
		}
		links.forEach(function (link) { link.title = link.textContent.trim(); link.setAttribute("aria-label", link.textContent.trim()); });
		setSidebar(true);   /* 06/12/2026 NGUYÊN TẮC «cây luôn đóng khi mở trang» — mở bằng nút cột trái; storageKey chỉ còn ghi */
		$("#wmSidebarToggle, #wmTreeRailOpen, #wmCotTraiNut").off("click.wmTree").on("click.wmTree", function () {
			var collapsed = root.getAttribute("data-sidebar") !== "collapsed";
			setSidebar(collapsed);
			try { localStorage.setItem(storageKey, collapsed ? "collapsed" : "expanded"); } catch (e) { }
		});
		var sections = links.map(function (link) { return root.querySelector(link.getAttribute("href")); }).filter(Boolean);
		function activate(section) {
			links.forEach(function (link) {
				var active = link.getAttribute("href") === "#" + section.id;
				link.classList.toggle("active", active);
				if (link.parentElement && link.parentElement.classList.contains("nav-item")) link.parentElement.classList.toggle("active", active);
				if (active) link.setAttribute("aria-current", "location"); else link.removeAttribute("aria-current");
			});
		}
		var pending = false;
		function updateActive() {
			pending = false;
			var edge = parseFloat(getComputedStyle(root).getPropertyValue("--sticky-top")) + 32;
			if (!Number.isFinite(edge)) edge = 32;
			var visible = sections.filter(function (section) { return section.getClientRects().length; });
			var active = visible[0];
			visible.forEach(function (section) { if (section.getBoundingClientRect().top <= edge) active = section; });
			if (active) activate(active);
		}
		function schedule() { if (!pending) { pending = true; requestAnimationFrame(updateActive); } }
		links.forEach(function (link) {
			link.addEventListener("click", function (event) {
				if (link.hasAttribute("aria-controls")) return;
				var section = root.querySelector(link.getAttribute("href"));
				if (!section) return;
				event.preventDefault();
				if (section.hasAttribute("data-toggle-section")) {
					if (!wmToggleSection(section.id)) return;   // vừa đóng: không cuộn
				}
				if (section.id === "wmPersonInsight" && root.hasAttribute("data-insight-collapsed")) {
					root.removeAttribute("data-insight-collapsed");
					section.setAttribute("aria-hidden", "false");
					if (typeof window.resizePhanViecDashboardCharts === "function") requestAnimationFrame(window.resizePhanViecDashboardCharts);
				}
				root.querySelectorAll("#wmSidebarNav a[aria-controls]").forEach(function (l) { l.classList.remove("active"); l.removeAttribute("aria-current"); if (l.parentElement) l.parentElement.classList.remove("active"); });
				section.scrollIntoView({ behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth", block: "start" });
				activate(section);
			});
		});
		// Capture ancestor scrolling as this view can also live inside a partial-view container.
		document.addEventListener("scroll", schedule, true);
		var observer = window.IntersectionObserver ? new IntersectionObserver(schedule, {threshold:[0,.1,.5,1]}) : null;
		if (observer) sections.forEach(function (section) { observer.observe(section); });
		$(window).off("resize.wmRefined").on("resize.wmRefined", schedule);
		var cleanup = new MutationObserver(function () {
			if (root.isConnected) return;
			document.removeEventListener("scroll", schedule, true);
			if (observer) observer.disconnect();
			$(window).off("resize.wmRefined");
			cleanup.disconnect();
		});
		cleanup.observe(document.body, { childList:true, subtree:true });
		syncSidebarPerson();
		updateActive();
	});
})(jQuery);

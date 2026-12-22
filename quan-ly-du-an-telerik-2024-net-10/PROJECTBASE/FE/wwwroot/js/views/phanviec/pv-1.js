	(function (window, $) {
		"use strict";
		var storageKey = "workHistory:v3:" + (window.__myId || "anonymous") + ":" + window.location.pathname.toLowerCase();
		var restoringPage = false;
		var daKhoiPhucTrang = {};   // 01/12/2026: tab nào đã khôi phục trang lưu (chỉ 1 lần mỗi tab)
		var scrollTimer = null;
		function emptyState() {
			return { activeTab: "all", tabs: {}, updatedAt: 0 };
		}
		function read() {
			try {
				return $.extend(true, emptyState(), JSON.parse(localStorage.getItem(storageKey) || "{}"));
			} catch (e) {
				return emptyState();
			}
		}
		function write(state) {
			state.updatedAt = Date.now();
			try { localStorage.setItem(storageKey, JSON.stringify(state)); } catch (e) { }
			return state;
		}
		function currentTab() {
			return (window.__currentStatusTab || read().activeTab || "all").toString().toLowerCase();
		}
		function tabState(state, key) {
			key = (key || currentTab()).toString().toLowerCase();
			state.tabs[key] = state.tabs[key] || { rowId: "", page: 1, pageSize: 0, scrollTop: 0, action: "" };
			return state.tabs[key];
		}
		function itemId(item) {
			if (!item) return "";
			var value = item.Id !== undefined ? item.Id : item.id;
			return value === undefined || value === null ? "" : String(value);
		}
		function rememberTab(key) {
			var state = read();
			state.activeTab = (key || "all").toString().toLowerCase();
			write(state);
		}
		function rememberRow(id, action) {
			var grid = $("#gridData").data("kendoGrid");
			var state = read();
			var saved = tabState(state);
			if (id !== undefined && id !== null && id !== "") saved.rowId = String(id);
			if (action) saved.action = action;
			if (grid && grid.dataSource) {
				saved.page = grid.dataSource.page() || 1;
				saved.pageSize = grid.dataSource.pageSize() || 0;
			}
			write(state);
		}
		function rememberSelection(grid) {
			if (!grid) return;
			var $row = grid.select().first();
			var id = itemId(grid.dataItem($row));
			if (id) rememberRow(id, "select");
		}
		function rememberAction(id, action) {
			rememberRow(id, action || "action");
		}
		function restoreGrid(grid) {
			if (!grid || !grid.dataSource) return;
			var state = read();
			var saved = tabState(state);
			var totalPages = Math.max(1, grid.dataSource.totalPages ? grid.dataSource.totalPages() : 1);
			var targetPage = Math.min(Math.max(Number(saved.page) || 1, 1), totalPages);
			/* 01/12/2026: chỉ khôi phục trang đã lưu MỘT lần cho mỗi tab (lúc mở trang / chuyển tab). Trước đây hàm chạy sau MỌI lần
			   tải lưới và kéo về trang đã lưu (chỉ lưu khi bấm dòng) → bấm sang trang 2, 3… luôn bị đẩy về trang 1. */
			var khoaTab = (state.activeTab || "all") + "|" + (window.__currentStatusTab || "");
			if (!daKhoiPhucTrang[khoaTab]) {
				daKhoiPhucTrang[khoaTab] = true;
				if (!restoringPage && targetPage !== grid.dataSource.page()) {
					restoringPage = true;
					grid.dataSource.page(targetPage);
					return;
				}
			}
			restoringPage = false;
			// Ghi lại trang đang xem để lần sau mở lại đúng trang
			if (Number(saved.page) !== grid.dataSource.page()) { saved.page = grid.dataSource.page() || 1; saved.pageSize = grid.dataSource.pageSize() || 0; write(state); }
			var $matched = $();
			grid.tbody.children("tr").each(function () {
				if (itemId(grid.dataItem(this)) === String(saved.rowId || "")) {
					$matched = $(this);
					return false;
				}
			});
			grid.tbody.children("tr").removeClass("table-active");
			if ($matched.length) {
				$matched.addClass("table-active").attr("tabindex", "-1");
			}
			var $content = grid.wrapper.find(".k-grid-content").first();
			$content.off("scroll.workHistory").on("scroll.workHistory", function () {
				var top = this.scrollTop;
				clearTimeout(scrollTimer);
				scrollTimer = setTimeout(function () {
					var latest = read();
					tabState(latest).scrollTop = top;
					write(latest);
				}, 120);
			});
			if ($matched.length && $content.length) {
				window.requestAnimationFrame(function () {
					var rowTop = $matched.position().top;
					var targetTop = $content.scrollTop() + rowTop - (($content.innerHeight() - $matched.outerHeight()) / 2);
					targetTop = Math.max(0, targetTop);
					$content.stop(true).scrollTop(targetTop);
					// Chỉ khôi phục vị trí trong grid; không focus dòng vì trình duyệt
					// hoặc Kendo có thể cuộn cả các container cha, làm khuất header.
				});
			} else if (saved.scrollTop > 0) {
				$content.scrollTop(saved.scrollTop);
			}
		}
		function removeRow(id) {
			var state = read();
			$.each(state.tabs, function (_, saved) {
				if (String(saved.rowId || "") === String(id || "")) {
					saved.rowId = "";
					saved.action = "delete";
				}
			});
			write(state);
		}
		window.WorkHistory = {
			read: read,
			rememberTab: rememberTab,
			rememberSelection: rememberSelection,
			rememberAction: rememberAction,
			restoreGrid: restoreGrid,
			removeRow: removeRow,
			clear: function () { try { localStorage.removeItem(storageKey); } catch (e) { } }
		};
	})(window, jQuery);

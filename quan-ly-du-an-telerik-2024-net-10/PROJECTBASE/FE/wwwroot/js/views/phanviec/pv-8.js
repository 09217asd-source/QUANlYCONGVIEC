/* =====================================================================
   CÂY THỐNG KÊ: DỰ ÁN › NGƯỜI THỰC HIỆN  (hoặc NGƯỜI › DỰ ÁN)
   - Dữ liệu: toàn bộ công việc theo bộ lọc + tab đang chọn (tải hết các trang, tối đa 5.000 dòng),
     KHÔNG tính bộ lọc của chính cây → bấm nút cây chỉ lọc lưới, không làm cây mất nhánh.
   - Bấm nút: Dự án → lọc DuAnId (window.__treeDuAnId); Người → lọc NguoiThucHienId
     (dùng lại filterDashboardPerson nên Bảng điều hành / thẻ nhân sự cập nhật như cũ).
   - Số: tổng việc · đỏ: quá hạn · vàng: chờ xác nhận · dòng phụ: giờ công & % hoàn thành.
   ===================================================================== */
(function (window, $) {
	"use strict";
	var PAGE = 200, MAX_ROWS = 5000, CACHE_TTL = 15000;
	var NONE_PROJECT = "Chưa có dự án", NONE_PERSON = "Chưa phân công";
	var state = { rows: [], sig: null, loadedAt: 0, req: null, timer: null, open: { all: true } };
	var mode = "project";
	try { mode = localStorage.getItem("wmTree:mode") === "person" ? "person" : "project"; } catch (e) { }

	function enc(v) { return kendo.htmlEncode(v == null ? "" : String(v)); }
	function norm(v) { return String(v || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").trim(); }
	function cleanId(v) {
		v = String(v == null ? "" : v).trim();
		return !v || v === "0" || v === "00000000-0000-0000-0000-000000000000" ? "" : v;
	}

	/* Tham số = bộ lọc của lưới, bỏ phần lọc do cây / thẻ nhân sự / cảnh báo gán vào */
	function treeParams() {
		var p = gridDataFilter();
		delete p.wmIncomingPersonId;
		p.Id = null; p.CongViecId = null; p.DuAnId = getKendoValue("FilterDuAnId", "kendoDropDownList") || null;
		if (window.__currentStatusTab === "mytasks") p.NguoiThucHienId = window.__myId || null;
		else if (window.__currentStatusTab !== "assigned") p.NguoiThucHienId = getKendoValue("FilterNguoiThucHienId", "kendoDropDownList") || null;
		if (window.__statNguoiThucHienId && String(p.NguoiThucHienId || "") === String(window.__statNguoiThucHienId)) p.NguoiThucHienId = null;
		return p;
	}

	function fetchAll(params) {
		var deferred = $.Deferred(), rows = [], seen = Object.create(null), page = 1, xhr = null, cancelled = false;
		var promise = deferred.promise();
		promise.abort = function () { cancelled = true; if (xhr) xhr.abort(); deferred.reject(null, "abort"); };
		// 01/12/2026: Việc đến lọc ở máy chủ như mọi tab (bỏ loader riêng)
		function readPage() {
			if (cancelled) return;
			xhr = $.ajax({
				url: '/QuanLyCongViec/GetListPhanViec', type: "GET", cache: false,
				data: $.extend({}, params, { page: page, pageSize: PAGE, skip: (page - 1) * PAGE, take: PAGE })
			}).done(function (res) {
				if (cancelled) return;
				var batch = res && (res.Data || res.data);
				if (!Array.isArray(batch)) { deferred.reject(null, "error"); return; }
				var added = 0;
				batch.forEach(function (item) {
					var key = String(item.Id || item.id || "").toLowerCase();
					if (key && seen[key]) return;
					if (key) seen[key] = true;
					rows.push(item); added++;
				});
				var total = getTotalFromGridResponse(res);
				if (rows.length < total && rows.length < MAX_ROWS && batch.length && added) { page++; readPage(); return; }
				deferred.resolve(rows);
			}).fail(function (a, b) { deferred.reject(a, b); });
		}
		readPage();
		return promise;
	}

	function loadWorkTree(force) {
		if (document.getElementById("wmSidebarCol") && document.getElementById("wmSidebarCol").hasAttribute("data-bo")) return;   /* 06/12/2026: chủ dự án BỎ cây Dự án / người thực hiện — không thống kê (đỡ tải toàn bộ danh sách) */
		var params = treeParams();
		var sig = JSON.stringify([window.__currentStatusTab, params]);
		if (!force && sig === state.sig && Date.now() - state.loadedAt < CACHE_TTL) { renderWorkTree(); return; }
		if (!force && state.req && state.reqSig === sig) return;
		if (state.req && state.req.abort) state.req.abort();
		state.reqSig = sig;
		$("#wmTreeMsg").removeClass("d-none text-danger").addClass("text-muted").html('<i class="fas fa-circle-notch fa-spin text-primary mr-2" aria-hidden="true"></i>Đang thống kê...');
		if (!force && thuDungLuoi(params, sig)) return;   // tải lần đầu: lưới đã có đủ dữ liệu → không gọi GetListPhanViec lần 2
		var req = state.req = fetchAll(params);
		req.done(function (rows) {
			if (state.req !== req) return;
			state.rows = rows; state.sig = sig; state.loadedAt = Date.now();
			renderWorkTree();
		}).fail(function (_, status) {
			if (state.req !== req || status === "abort") return;
			$("#wmTreeMsg").removeClass("d-none text-muted").addClass("text-danger").html('<i class="fas fa-exclamation-triangle mr-2" aria-hidden="true"></i>Không thống kê được dữ liệu.');
		}).always(function () { if (state.req === req) { state.req = null; state.reqSig = null; } });
	}

	/* 30/11/2026 — trang tải lần đầu gọi GetListPhanViec 2 lần (lưới + cây). Cây DÙNG LẠI dữ liệu lưới khi:
	   cùng bộ lọc (so theo khoá đã sắp xếp), lưới không lọc cột riêng, không phải tab "assigned" (tải riêng),
	   và lưới đã có ĐỦ mọi dòng trong 1 trang (total ≤ số dòng). Lưới chưa đọc xong → chờ dataBound (tối đa 4 giây rồi tải như cũ).
	   Mọi trường hợp khác (lọc, làm mới, đổi tab, nhiều trang) vẫn gọi fetchAll như trước. */
	function khoaChuan(o) { var k = {}; Object.keys(o || {}).sort().forEach(function (x) { var v = o[x]; k[x] = v === undefined || v === "" ? null : v; }); return JSON.stringify(k); }
	function khoaLuoi() { var g = gridDataFilter(); delete g.wmIncomingPersonId; if (!g.Id) g.Id = null; if (!g.CongViecId) g.CongViecId = null; return khoaChuan(g) + "|" + window.__currentStatusTab; }
	/* Ghi lại bộ lọc lưới THỰC SỰ dùng cho lần đọc gần nhất (requestStart) + đang đọc hay không (requestEnd)
	   → cây chỉ dùng lại dữ liệu lưới khi bộ lọc đó trùng đúng bộ lọc cây cần, không bao giờ lấy nhầm dữ liệu cũ. */
	window.wmTheoDoiLuoi = function (ds) {
		if (!ds || ds.__wmTheoDoi) return; ds.__wmTheoDoi = true;
		ds.bind("requestStart", function () { window.__wmLuoiDangDoc = true; try { window.__wmLuoiThamSo = khoaLuoi(); } catch (e) { window.__wmLuoiThamSo = null; } });
		ds.bind("requestEnd", function () { window.__wmLuoiDangDoc = false; });
		ds.bind("error", function () { window.__wmLuoiDangDoc = false; window.__wmLuoiThamSo = null; });
	};
	function choLuoi(grid) {
		if (state.choLuoi) return;
		state.choLuoi = true;
		grid.one("dataBound", function () { if (!state.choLuoi) return; state.choLuoi = false; loadWorkTree(false); });
		setTimeout(function () { if (!state.choLuoi) return; state.choLuoi = false; state.boQuaMotLan = true; loadWorkTree(false); }, 4000);
	}
	function thuDungLuoi(params, sig) {
		if (state.boQuaMotLan) { state.boQuaMotLan = false; return false; }   // lưới không trả kịp → lần này tải như cũ
		if (window.__workViewMode === "gantt") return false;
		var grid = $("#gridData").data("kendoGrid"), ds = grid && grid.dataSource;
		if (!ds) return false;
		var f = ds.filter(); if (f && f.filters && f.filters.length) return false;
		var g = gridDataFilter(); delete g.wmIncomingPersonId; if (!g.Id) g.Id = null; if (!g.CongViecId) g.CongViecId = null;
		if (khoaChuan(g) !== khoaChuan(params)) return false;            // lưới đang lọc khác cây (chọn nút cây, cảnh báo…)
		var khoa = khoaChuan(params) + "|" + window.__currentStatusTab;
		if (!window.__wmLuoiThamSo) {                                      // lần tải đầu: lưới đã đọc trước khi kịp ghi bộ lọc
			if (state.sig) return false;
			if (!window.__wmLuoiDaDoc) { choLuoi(grid); return true; }
		} else {
			if (window.__wmLuoiDangDoc) { choLuoi(grid); return true; }     // đổi tab/lọc: lưới đang đọc → chờ xong rồi xét
			if (window.__wmLuoiThamSo !== khoa) return false;              // dữ liệu lưới thuộc bộ lọc khác → tải như cũ
		}
		var rows = ds.data(); if (ds.total() > rows.length) return false;  // nhiều trang → cây cần tải đủ
		rows = rows.toJSON ? rows.toJSON() : $.makeArray(rows);
		state.rows = rows; state.sig = sig; state.loadedAt = Date.now();
		renderWorkTree();
		return true;
	}

	/* Lưu ý: tránh tên trường trùng hàm của Kendo Node/Model (id, parent, level) */
	function projectOf(r) { var id = cleanId(r.DuAnId); return { key: id || "__none__", refId: id, name: $.trim(r.DuAn || "") || NONE_PROJECT, none: !id }; }
	function personOf(r) { var id = cleanId(r.NguoiThucHienId); return { key: id || "__none__", refId: id, name: $.trim(r.NguoiThucHien || r.NguoiThucHienUser || r.UserName || "") || NONE_PERSON, none: !id }; }
	function pick(n) { return { name: n.name, refId: n.refId, none: n.none, count: n.count, overdue: n.overdue, pending: n.pending, done: n.done, hours: n.hours }; }

	function newStat() { return { count: 0, overdue: 0, pending: 0, done: 0, hours: 0 }; }
	function addStat(st, r) {
		st.count++;
		if (isWorkOverdue(r)) st.overdue++;
		if (!r.IsXacNhan) st.pending++;
		if (Number(r.TrangThaiId) === 6) st.done++;
		st.hours += getWorkNumber(r, ["TongThoiGianThucHien", "SoGioCong", "GioCongThucTe"]);
	}

	function buildItems() {
		var q = norm($("#wmTreeSearch").val());
		var root = newStat(), groups = {};
		state.rows.forEach(function (r) {
			var p = projectOf(r), u = personOf(r);
			var a = mode === "project" ? p : u, b = mode === "project" ? u : p;
			addStat(root, r);
			var g = groups[a.key] || (groups[a.key] = $.extend({ kids: {} }, a, newStat()));
			addStat(g, r);
			var k = g.kids[b.key] || (g.kids[b.key] = $.extend({}, b, newStat()));
			addStat(k, r);
		});
		function order(a, b) { return (a.none ? 0 : 1) - (b.none ? 0 : 1) || b.count - a.count || a.name.localeCompare(b.name, "vi"); }
		var pa = mode === "project" ? "p" : "u", pb = mode === "project" ? "u" : "p";
		var kindA = mode === "project" ? "project" : "person", kindB = mode === "project" ? "person" : "project";
		var items = Object.keys(groups).map(function (k) { return groups[k]; }).sort(order).map(function (g) {
			var gid = pa + ":" + g.key, gMatch = !q || norm(g.name).indexOf(q) >= 0;
			var gKind = g.none ? "none" : kindA;
			var kids = Object.keys(g.kids).map(function (k) { return g.kids[k]; }).sort(order)
				.filter(function (k) { return gMatch || norm(k.name).indexOf(q) >= 0; })
				.map(function (k) {
					return $.extend(pick(k), {
						uid2: gid + "|" + pb + ":" + k.key, kind: k.none ? "none" : kindB, depth: 2, ownKind: kindB,
						grpKind: gKind, grpRefId: g.refId, grpName: g.name, grpUid: gid
					});
				});
			if (!gMatch && !kids.length) return null;
			return $.extend(pick(g), { uid2: gid, kind: gKind, ownKind: kindA, depth: 1, items: kids, expanded: !!q || !!state.open[gid] });
		}).filter(Boolean);
		return [$.extend(pick(root), { uid2: "all", name: "Tất cả công việc", kind: "all", depth: 0, items: items, expanded: true })];
	}

	/* Nút đang chọn suy ra từ bộ lọc hiện tại (để khớp khi lọc từ nơi khác) */
	function selectedKey() {
		var d = cleanId(window.__treeDuAnId), u = cleanId(window.__statNguoiThucHienId);
		if (mode === "project") return d && u ? "p:" + d + "|u:" + u : d ? "p:" + d : "";
		return u && d ? "u:" + u + "|p:" + d : u ? "u:" + u : "";
	}

	var KIND = {
		all: { icon: "fas fa-layer-group", tone: "text-primary", name: "font-weight-bold", attr: "all" },
		none: { icon: "fas fa-exclamation-circle", tone: "text-danger", name: "font-italic text-danger", attr: "none" },
		project: { icon: "fas fa-project-diagram", tone: "text-muted", name: "font-weight-bold", attr: "donvi" },
		person: { icon: "fas fa-user", tone: "text-muted", name: "", attr: "phongban" }
	};

	function nodeTemplate(e) {
		var it = e.item, k = KIND[it.kind] || KIND.all;
		var pct = it.count ? Math.round(it.done * 100 / it.count) : 0;
		var tip = it.name + " – " + it.count + " việc, " + it.overdue + " quá hạn, " + it.pending + " chờ xác nhận, " + kendo.toString(it.hours, "n1") + " giờ công" + (it.kind === "none" && it.depth === 1 ? " (nhóm này không lọc được, hãy chọn nhánh con)" : "");
		/* Tên chiếm hết bề ngang (không bị nhóm badge chen); giờ công + badge nằm ở dòng phụ bên dưới */
		return '<span class="d-flex align-items-start w-100" data-tree-node="' + k.attr + '" title="' + enc(tip) + '">' +
			'<i class="' + k.icon + ' fa-fw flex-shrink-0 mt-1 mr-2 ' + k.tone + '" aria-hidden="true"></i>' +
			'<span data-tree-name><span class="d-block text-body ' + k.name + '">' + enc(it.name) + '</span>' +
			'<span class="d-flex flex-wrap align-items-center mt-1">' +
			'<span class="badge badge-pill badge-light border text-primary mr-1" title="' + it.count + ' việc">' + kendo.toString(it.count, "n0") + '</span>' +
			(it.overdue ? '<span class="badge badge-pill badge-danger mr-1" title="' + it.overdue + ' việc quá hạn">' + it.overdue + '</span>' : '') +
			(it.pending ? '<span class="badge badge-pill badge-warning mr-1" title="' + it.pending + ' việc chờ xác nhận">' + it.pending + '</span>' : '') +
			'<small class="text-muted text-nowrap ml-1">' + kendo.toString(it.hours, "n1") + ' giờ · ' + pct + '% xong</small>' +
			'</span></span></span>';
	}

	function renderWorkTree() {
		var $tv = $("#wmTreeView");
		if (!$tv.length) return;
		var tv = $tv.data("kendoTreeView");
		var ds = new kendo.data.HierarchicalDataSource({ data: buildItems(), schema: { model: { id: "uid2", children: "items" } } });
		if (!tv) {
			tv = $tv.kendoTreeView({
				dataSource: ds,
				dataTextField: "name",
				template: nodeTemplate,
				select: function (e) {
					var it = this.dataItem(e.node);
					if (!it) return;
					e.preventDefault();
					setTimeout(function () { selectWorkTreeNode(it.kind === "all" ? null : it); }, 0);
				},
				expand: function (e) { var it = this.dataItem(e.node); if (it) state.open[it.uid2] = true; },
				collapse: function (e) { var it = this.dataItem(e.node); if (it) state.open[it.uid2] = false; }
			}).data("kendoTreeView");
		} else {
			tv.setDataSource(ds);
		}
		var key = selectedKey(), node = ds.get(key || "all");
		if (node) tv.select(tv.findByUid(node.uid)); else tv.select($());
		var first = ds.data()[0], empty = !first || !first.items.length;
		$("#wmTreeMsg").toggleClass("d-none", !empty).removeClass("text-danger").addClass("text-muted")
			.text(empty ? "Không có công việc phù hợp" : "");
		var label = treeLabel();
		$("#wmTreeNote").text(label ? "Lọc: " + label : (state.rows.length >= MAX_ROWS ? "Đang thống kê " + MAX_ROWS + " việc đầu tiên" : ""));   // gọn: không lọc thì ẩn dòng ghi chú
		$("#wmTreeClear, #wmTreeRailBadge").toggleClass("d-none", !key);
		$("[data-tree-mode]").each(function () {
			var on = this.getAttribute("data-tree-mode") === mode;
			$(this).removeClass("btn-primary").addClass("btn-light border").toggleClass("active text-primary", on).toggleClass("text-body", !on).attr("aria-pressed", on ? "true" : "false");
		});
	}

	function treeLabel() {
		var parts = [];
		if (cleanId(window.__treeDuAnId)) parts.push(window.__treeDuAnName || "Dự án");
		if (cleanId(window.__statNguoiThucHienId)) parts.push(window.__statNguoiThucHienName || "Nhân sự");
		return parts.join(" › ");
	}

	function clearPerson() {
		window.__statNguoiThucHienId = null;
		window.__statNguoiThucHienName = "";
		var ddl = $("#FilterNguoiThucHienId").data("kendoDropDownList");
		if (ddl) ddl.value("");
		$("#pendingPeopleList .btn, #workloadPeopleList .btn").removeClass("active");
		if (typeof syncSidebarPerson === "function") syncSidebarPerson();
	}

	function selectWorkTreeNode(it) {
		wmClearIncomingSelection();
		window.__warningWorkId = null;
		if (!it) {
			window.__treeDuAnId = null; window.__treeDuAnName = "";
			clearPerson();
			renderWorkTree();
			refreshGrid(0);
			return;
		}
		/* Nút tự thân + nút cha (nếu là nhánh con); nhóm "Chưa có dự án / Chưa phân công" không có Id */
		var self = { kind: it.ownKind, refId: it.refId, name: it.name };
		var grp = it.depth === 2 ? { kind: it.grpKind, refId: it.grpRefId, name: it.grpName } : null;
		if (it.depth === 1 && it.kind === "none") {
			state.open[it.uid2] = !state.open[it.uid2];
			renderWorkTree();
			if (window.toastr) toastr.info("Nhóm \"" + it.name + "\" không lọc được, hãy chọn nhánh con.");
			return;
		}
		var project = self.kind === "project" && self.refId ? self : (grp && grp.kind === "project" ? grp : null);
		var person = self.kind === "person" && self.refId ? self : (grp && grp.kind === "person" ? grp : null);
		if (it.grpUid) state.open[it.grpUid] = true;
		state.open[it.uid2] = true;
		window.__treeDuAnId = project ? project.refId : null;
		window.__treeDuAnName = project ? project.name : "";
		if (person && person.refId) {
			/* Dùng lại luồng lọc người có sẵn: đổi Bảng điều hành, thẻ nhân sự và tải lại lưới */
			window.filterDashboardPerson(person.refId, person.name);
		} else {
			clearPerson();
			refreshGrid(0);
		}
		renderWorkTree();
	}

	function setWorkTreeMode(m) {
		mode = m === "person" ? "person" : "project";
		try { localStorage.setItem("wmTree:mode", mode); } catch (e) { }
		$("#wmTreeTitle").text(mode === "project" ? "Dự án / người thực hiện" : "Người thực hiện / dự án");
		renderWorkTree();
	}

	window.loadWorkTree = loadWorkTree;
	window.renderWorkTree = renderWorkTree;
	window.selectWorkTreeNode = selectWorkTreeNode;
	window.setWorkTreeMode = setWorkTreeMode;
	window.scheduleWorkTree = function (delay) {
		clearTimeout(state.timer);
		state.timer = setTimeout(function () { loadWorkTree(false); }, typeof delay === "number" ? delay : 150);
	};

	$(function () {
		setWorkTreeMode(mode);
		var t = null;
		$(document).off("input.wmTree", "#wmTreeSearch").on("input.wmTree", "#wmTreeSearch", function () {
			clearTimeout(t); t = setTimeout(renderWorkTree, 160);
		});
	});
})(window, jQuery);

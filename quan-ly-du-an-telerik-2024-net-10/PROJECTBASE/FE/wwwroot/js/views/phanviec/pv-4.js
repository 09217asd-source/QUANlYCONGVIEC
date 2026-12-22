	(function (window, $) {
		"use strict";
		var dashboardRequest = null;
		var dashboardResizeTimer = null;
		var dashboardLastSignature = null;
		var dashboardLastLoadedAt = 0;
		var dashboardInFlightSignature = null;
		var dashboardRenderToken = 0;
		var dashboardCacheTtl = 15000;
		function runDashboardWhenIdle(callback) {
			if (window.requestIdleCallback) return window.requestIdleCallback(callback, { timeout: 500 });
			return window.setTimeout(function () { callback(null); }, 0);
		}
		function scheduleDashboardCharts(data) {
			var renderToken = ++dashboardRenderToken;
			var tasks = [
				function () { safeCreateDashboardChart("#wmChartAllPeople", function () { createDashboardPeopleChart("#wmChartAllPeople", readValue(data, "AllPeople")); }); },
				function () { safeCreateDashboardChart("#wmChartAllPeopleSummary", function () { createDashboardPeopleSummaryDonut("#wmChartAllPeopleSummary", readValue(data, "AllPeople")); }); },
				function () { safeCreateDashboardChart("#wmChartMyDepartmentPeople", function () { createDashboardPeopleChart("#wmChartMyDepartmentPeople", readValue(data, "MyDepartmentPeople")); }); },
				function () { safeCreateDashboardChart("#wmChartDepartments", function () { createDashboardDepartmentChart("#wmChartDepartments", readValue(data, "Departments")); }); },
				function () { safeCreateDashboardChart("#wmChartProjects", function () { createDashboardProjectChart("#wmChartProjects", readValue(data, "Projects")); }); },
				function () { safeCreateDashboardChart("#wmChartAllTimeline", function () { createDashboardTimelineChart("#wmChartAllTimeline", readValue(data, "AllTimeline")); }); },
				function () { safeCreateDashboardChart("#wmChartMyTimeline", function () { createDashboardTimelineChart("#wmChartMyTimeline", readValue(data, "MyTimeline")); }); }
			];
			function renderNext(deadline) {
				if (renderToken !== dashboardRenderToken) return;
				var rendered = 0;
				while (tasks.length && (rendered < 1 || (deadline && deadline.timeRemaining() > 8))) {
					tasks.shift()();
					rendered++;
				}
				if (tasks.length) runDashboardWhenIdle(renderNext);
				else syncPersonInsightHeight();
			}
			runDashboardWhenIdle(renderNext);
		}
		function readValue(source, name) {
			if (!source) return null;
			var camelName = name.charAt(0).toLowerCase() + name.substring(1);
			return source[camelName] !== undefined ? source[camelName] : source[name];
		}
		function arrayValue(value) {
			return $.isArray(value) ? value : [];
		}
		function numberValue(value) {
			value = Number(value);
			return isFinite(value) ? value : 0;
		}
		function formatDashboardNumber(value, decimals) {
			return kendo.toString(numberValue(value), "n" + (decimals || 0));
		}
		function shortenDashboardText(value, length) {
			value = $.trim(String(value || "Chưa xác định"));
			return value.length > length ? value.substring(0, length - 1) + "…" : value;
		}
		function dashboardDate(value) {
			if (!value) return null;
			return value instanceof Date ? value : kendo.parseDate(value);
		}
		function warningRows(data, names) {
			var warnings = readValue(data, "Warnings") || {};
			for (var i = 0; i < names.length; i++) {
				var value = readValue(data, names[i]);
				if ($.isArray(value)) return value;
				value = readValue(warnings, names[i]);
				if ($.isArray(value)) return value;
			}
			return null;
		}
		function warningBoolean(value) {
			return value === true || value === 1 || value === "1" || String(value).toLowerCase() === "true";
		}
		function normalizeWarning(item) {
			return {
				Id: readValue(item, "Id") || readValue(item, "CongViecId"),
				Name: readValue(item, "TenCongViec") || readValue(item, "Name") || "Chưa có tên công việc",
				Project: readValue(item, "DuAn") || readValue(item, "TenDuAn") || "",
				DueDate: dashboardDate(readValue(item, "DuKienDenNgay") || readValue(item, "HanHoanThanh") || readValue(item, "NgayHetHan")),
				CreatedDate: dashboardDate(readValue(item, "NgayTao") || readValue(item, "CreatedDate") || readValue(item, "CreateDate"))
			};
		}
		function renderWarningList(selector, countSelector, rows, kind) {
			rows = arrayValue(rows).map(normalizeWarning);
			$(countSelector).text(formatDashboardNumber(rows.length));
			var $list = $(selector).empty();
			if (!rows.length) {
				$list.append($("<div>", { "class": "list-group-item text-muted small", text: kind === "overdue" ? "Không có công việc quá hạn chờ duyệt." : "Không có công việc mới chờ duyệt." }));
				return;
			}
			rows.slice(0, 8).forEach(function (item) {
				var date = kind === "overdue" ? item.DueDate : item.CreatedDate;
				var dateText = date ? kendo.toString(date, "dd/MM") : "";
				var $content = $("<span>", { "class": "d-flex flex-column mr-auto", style: "min-width:0" }).append($("<span>", { "class": "font-weight-bold text-truncate", text: item.Name }));
				if (item.Project) $content.append($("<small>", { "class": "text-muted text-truncate", text: item.Project }));
				$("<button>", { type: "button", "class": "list-group-item list-group-item-action d-flex align-items-center text-left", title: "Lọc bảng theo công việc: " + item.Name })
					.append($("<i>", { "class": "fas fa-circle small mr-3 " + (kind === "overdue" ? "text-danger" : "text-warning") }), $content, $("<span>", { "class": "badge " + (kind === "overdue" ? "badge-danger" : "badge-warning") + " ml-2", text: dateText }))
					.on("click", function () { window.filterGridByWarning(item.Id, item.Name); }).appendTo($list);
			});
			if (rows.length > 8) {
				$("<button>", { type: "button", "class": "list-group-item list-group-item-action text-center font-weight-bold text-primary", text: "Xem tất cả " + rows.length + " công việc" })
					.on("click", function () { window.filterGridByWarning(null, ""); }).appendTo($list);
			}
		}
		window.renderWorkWarningsFromGrid = function (grid) {
			if (!grid || !grid.dataSource) return;
			var rows = grid.dataSource.view() || [];
			var today = new Date();
			today = new Date(today.getFullYear(), today.getMonth(), today.getDate());
			var pending = rows.filter(function (item) {
				var isLeaderApproval = warningBoolean(readValue(item, "IsLanhDao"));
				var isConfirmed = warningBoolean(readValue(item, "IsXacNhan"));
				return isLeaderApproval && !isConfirmed;
			});
			var overdue = pending.filter(function (item) {
				var dueDate = dashboardDate(readValue(item, "DuKienDenNgay") || readValue(item, "HanHoanThanh") || readValue(item, "NgayHetHan"));
				if (!dueDate) return false;
				dueDate = new Date(dueDate.getFullYear(), dueDate.getMonth(), dueDate.getDate());
				return dueDate <= today;
			});
			pending.sort(function (a, b) {
				var aDate = dashboardDate(readValue(a, "NgayTao") || readValue(a, "CreatedDate") || readValue(a, "CreateDate"));
				var bDate = dashboardDate(readValue(b, "NgayTao") || readValue(b, "CreatedDate") || readValue(b, "CreateDate"));
				return (bDate ? bDate.getTime() : 0) - (aDate ? aDate.getTime() : 0);
			});
			renderWarningList("#wmOverdueWarningList", "#wmOverdueWarningCount", overdue, "overdue");
			renderWarningList("#wmNewPendingWarningList", "#wmNewPendingWarningCount", pending, "pending");
		};
		window.filterGridByWarning = function (id, name) {
			window.__warningWorkId = id ? String(id) : null;
			window.__statNguoiThucHienId = null;
			window.__statNguoiThucHienName = "";
			var person = $("#FilterNguoiThucHienId").data("kendoDropDownList");
			if (person) person.value("");
			$("#TextSearch").val(name || "");
			syncQuickSearchState(false);
			applyStatusTab("choduyet", { reloadGrid: false, persist: true });
			refreshGrid(0);
			if ($(window).width() < 1200) {
				var top = $("#gridData").offset();
				if (top) $("html,body").stop(true).scrollTop(Math.max(0, top.top - 92));
			}
		};
		function destroyDashboardChart(selector) {
			var chart = $(selector).data("kendoChart");
			if (chart) chart.destroy();
			$(selector).removeAttr("style").empty();
		}
		function showDashboardEmpty(selector, message) {
			destroyDashboardChart(selector);
			$(selector).html('<div class="d-flex align-items-center justify-content-center text-muted py-5"><span>' + kendo.htmlEncode(message || "Chưa có dữ liệu") + '</span></div>');
		}
		function safeCreateDashboardChart(selector, callback) {
			try {
				if (!$.fn.kendoChart) {
					showDashboardEmpty(selector, "Chưa nạp module Kendo Chart (kendo.dataviz.min.js)");
					return;
				}
				callback();
			} catch (error) {
				showDashboardEmpty(selector, "Không thể khởi tạo biểu đồ");
				if (window.console && console.error) console.error("PhanViec dashboard chart:", selector, error);
			}
		}
		function setDashboardWarning(selector, data, predicate) {
			var $card = $(selector).closest(".card");
			var $headContent = $card.find(".card-header > div").first();
			$card.removeClass("card-outline card-warning card-danger");
			$headContent.find("[data-chart-warning]").remove();
			if (!data.length) {
				$card.addClass("card-outline card-danger");
				$headContent.append('<span class="badge badge-danger mt-1" data-chart-warning><i class="fas fa-exclamation-circle mr-1"></i>Không phát sinh dữ liệu</span>');
				return;
			}
			var warningCount = data.filter(predicate).length;
			if (!warningCount) return;
			$card.addClass(warningCount === data.length ? "card-outline card-danger" : "card-outline card-warning");
			$headContent.append('<span class="badge badge-warning mt-1" data-chart-warning><i class="fas fa-exclamation-triangle mr-1"></i>' + warningCount + '/' + data.length + ' mục chưa phát sinh</span>');
		}
		function normalizeDashboardPeople(rows) {
			return arrayValue(rows).map(function (item) {
				var isMine = !!readValue(item, "IsMine");
				var fullName = readValue(item, "Name") || "Chưa xác định";
				var workCount = numberValue(readValue(item, "WorkCount"));
				var totalHours = numberValue(readValue(item, "TotalHours"));
				var hasNoData = workCount <= 0 && totalHours <= 0;
				return {
					Id: readValue(item, "Id"),
					Name: (isMine ? "★ " : "") + (hasNoData ? "⚠ " : "") + fullName,
					FullName: fullName,
					WorkCount: workCount,
					TotalHours: totalHours,
					CompletedHours: numberValue(readValue(item, "CompletedHours")),
					IncompleteHours: numberValue(readValue(item, "IncompleteHours")),
					IsMine: isMine,
					HasNoData: hasNoData,
					TotalColor: hasNoData ? "#f59e0b" : isMine ? "#4f46e5" : "#6ea8ed"
				};
			});
		}
		function createDashboardPeopleChart(selector, rows) {
			var data = normalizeDashboardPeople(rows);
			setDashboardWarning(selector, data, function (item) { return item.HasNoData; });
			if (!data.length) {
				showDashboardEmpty(selector, "Không có dữ liệu nhân sự trong khoảng thời gian này");
				return;
			}
			destroyDashboardChart(selector);
			$(selector).height(Math.max(280, data.length * 30 + 70));
			$(selector).kendoChart({
				dataSource: { data: data },
				chartArea: { background: "transparent" },
				legend: { position: "bottom", labels: { font: "10px Inter, Segoe UI" } },
				seriesDefaults: { type: "bar", gap: 1.05, spacing: .14, labels: { visible: false }, highlight: { visible: false } },
				series: [
					{ field: "TotalHours", categoryField: "Name", name: "Tổng giờ", colorField: "TotalColor" },
					{ field: "CompletedHours", categoryField: "Name", name: "Hoàn thành", color: "#35a777" },
					{ field: "IncompleteHours", categoryField: "Name", name: "Chưa hoàn thành", color: "#efa84a" }
				],
				categoryAxis: {
					labels: { font: "9px Inter, Segoe UI", template: function (e) { return shortenDashboardText(e.value, 23); } },
					majorGridLines: { visible: false },
					line: { visible: false }
				},
				valueAxis: {
					min: 0,
					labels: { format: "{0:n0}", font: "9px Inter, Segoe UI" },
					majorGridLines: { color: "#edf1f5" },
					line: { visible: false }
				},
				tooltip: {
					visible: false,
					template: function (e) {
						var item = e.dataItem || {};
						return "<strong>" + kendo.htmlEncode(item.FullName || e.category) + "</strong><br>" +
							"Công việc: " + formatDashboardNumber(item.WorkCount) + "<br>" +
							kendo.htmlEncode(e.series.name) + ": " + formatDashboardNumber(e.value, 2) + " giờ";
					}
				},
				seriesClick: function (e) {
					if (e.dataItem && e.dataItem.Id) filterDashboardPerson(e.dataItem.Id, e.dataItem.FullName);
				}
			});
		}
		function createDashboardPeopleSummaryDonut(selector, rows) {
			var people = normalizeDashboardPeople(rows);
			var palette = ["#4f7fd8", "#35a777", "#efa84a", "#a78bfa", "#f472b6", "#22c1c3", "#94a3b8"];
			people = people.filter(function (item) {
				return item.TotalHours > 0 || item.CompletedHours > 0 || item.IncompleteHours > 0;
			});
			if (!people.length) {
				showDashboardEmpty(selector, "Không có dữ liệu giờ công theo cá nhân");
				return;
			}
			destroyDashboardChart(selector);
			$(selector).height(Math.max(320, Math.ceil(people.length / 7) * 36 + 284)).kendoChart({
				chartArea: { background: "transparent" },
				legend: {
					position: "bottom",
					labels: { font: "10px Inter, Segoe UI" }
				},
				series: [
					{ type: "donut", name: "Tổng giờ", data: people.map(function (item, index) { return { category: item.FullName, value: item.TotalHours, color: palette[index % palette.length], personId: item.Id, completed: item.CompletedHours, incomplete: item.IncompleteHours }; }), field: "value", categoryField: "category", colorField: "color", holeSize: 62, size: 34, highlight: { visible: false } }
				],
				tooltip: { visible: false },
				seriesClick: function (e) {
					if (e.dataItem && e.dataItem.personId) filterDashboardPerson(e.dataItem.personId, e.dataItem.category);
				}
			});
		}
		function createDashboardDepartmentChart(selector, rows) {
			var palette = ["#60a5fa", "#34a77b", "#f0a64a", "#a78bfa", "#f472b6", "#22c1c3", "#94a3b8"];
			var data = arrayValue(rows).map(function (item, index) {
				var isMine = !!readValue(item, "IsMine");
				var fullName = readValue(item, "Name") || "Chưa xác định phòng";
				var workCount = numberValue(readValue(item, "WorkCount"));
				var totalHours = numberValue(readValue(item, "TotalHours"));
				var hasNoData = workCount <= 0 && totalHours <= 0;
				return {
					Id: readValue(item, "Id"),
					Name: (isMine ? "★ " : "") + (hasNoData ? "⚠ " : "") + fullName,
					FullName: fullName,
					TotalHours: totalHours,
					CompletedHours: numberValue(readValue(item, "CompletedHours")),
					IncompleteHours: numberValue(readValue(item, "IncompleteHours")),
					WorkCount: workCount,
					PeopleCount: numberValue(readValue(item, "PeopleCount")),
					HasNoData: hasNoData,
					Color: hasNoData ? "#f59e0b" : isMine ? "#4f46e5" : palette[index % palette.length]
				};
			});
			setDashboardWarning(selector, data, function (item) { return item.HasNoData; });
			if (!data.length) {
				showDashboardEmpty(selector, "Không có dữ liệu phòng ban");
				return;
			}
			destroyDashboardChart(selector);
			$(selector).height(Math.max(280, Math.ceil(data.length / 6) * 34 + 246)).kendoChart({
				chartArea: { background: "transparent" },
				legend: { position: "bottom", labels: { font: "9px Inter, Segoe UI" } },
				series: [{
					type: "donut",
					data: data,
					field: "TotalHours",
					categoryField: "Name",
					colorField: "Color",
					holeSize: 40,
					highlight: { visible: false },
					labels: { visible: true, position: "outsideEnd", template: "#= kendo.toString(percentage, 'p0') #", font: "9px Inter" }
				}],
				tooltip: {
					visible: false,
					template: function (e) {
						var item = e.dataItem || {};
						return "<strong>" + kendo.htmlEncode(item.FullName) + "</strong><br>" +
							"Giờ công: " + formatDashboardNumber(item.TotalHours, 2) + "<br>" +
							"Công việc: " + formatDashboardNumber(item.WorkCount) + " · Nhân sự: " + formatDashboardNumber(item.PeopleCount) + "<br>" +
							"Hoàn thành: " + formatDashboardNumber(item.CompletedHours, 2) + " giờ<br>" +
							"Chưa hoàn thành: " + formatDashboardNumber(item.IncompleteHours, 2) + " giờ";
					}
				},
				seriesClick: function (e) {
					if (e.dataItem && e.dataItem.Id) filterDashboardDepartment(e.dataItem.Id);
				}
			});
		}
		function createDashboardProjectChart(selector, rows) {
			var data = arrayValue(rows).map(function (item) {
				var name = readValue(item, "Name") || "Không thuộc dự án";
				var workCount = numberValue(readValue(item, "WorkCount"));
				var totalHours = numberValue(readValue(item, "TotalHours"));
				var hasNoData = workCount <= 0 && totalHours <= 0;
				return {
					Id: readValue(item, "Id"),
					Name: name,
					ShortName: (hasNoData ? "⚠ " : "") + shortenDashboardText(name, 25),
					TotalHours: totalHours,
					WorkCount: workCount,
					PeopleCount: numberValue(readValue(item, "PeopleCount")),
					HasNoData: hasNoData,
					Color: hasNoData ? "#f59e0b" : "#4f7fd8"
				};
			});
			setDashboardWarning(selector, data, function (item) { return item.HasNoData; });
			if (!data.length) {
				showDashboardEmpty(selector, "Không có dự án trong khoảng thời gian này");
				return;
			}
			destroyDashboardChart(selector);
			$(selector).height(Math.max(240, data.length * 28 + 65)).kendoChart({
				dataSource: { data: data },
				chartArea: { background: "transparent" },
				legend: { visible: false },
				series: [{ type: "bar", field: "TotalHours", categoryField: "ShortName", colorField: "Color", gap: .65, highlight: { visible: false } }],
				categoryAxis: { labels: { font: "9px Inter, Segoe UI" }, majorGridLines: { visible: false }, line: { visible: false } },
				valueAxis: { min: 0, labels: { format: "{0:n0}", font: "9px Inter" }, majorGridLines: { color: "#edf1f5" }, line: { visible: false } },
				tooltip: {
					visible: false,
					template: function (e) {
						var item = e.dataItem || {};
						return "<strong>" + kendo.htmlEncode(item.Name) + "</strong><br>" +
							"Giờ công: " + formatDashboardNumber(item.TotalHours, 2) + "<br>" +
							"Công việc: " + formatDashboardNumber(item.WorkCount) + " · Nhân sự: " + formatDashboardNumber(item.PeopleCount);
					}
				},
				seriesClick: function (e) {
					if (e.dataItem && e.dataItem.Id) filterDashboardProject(e.dataItem.Id);
				}
			});
		}
		function createDashboardTimelineChart(selector, rows) {
			var data = arrayValue(rows).map(function (item) {
				var workCount = numberValue(readValue(item, "WorkCount"));
				var totalHours = numberValue(readValue(item, "TotalHours"));
				return {
					Date: kendo.parseDate(readValue(item, "Date")),
					WorkCount: workCount,
					TotalHours: totalHours,
					HasNoData: workCount <= 0 && totalHours <= 0
				};
			}).filter(function (item) { return !!item.Date; });
			setDashboardWarning(selector, data, function (item) { return item.HasNoData; });
			if (!data.length) {
				showDashboardEmpty(selector, "Không có dữ liệu theo ngày");
				return;
			}
			destroyDashboardChart(selector);
			$(selector).height(Math.max(280, Math.ceil(data.length / 14) * 34 + 246)).kendoChart({
				dataSource: { data: data },
				chartArea: { background: "transparent" },
				legend: { position: "bottom", labels: { font: "10px Inter" } },
				seriesDefaults: { highlight: { visible: false } },
				series: [
					{ type: "column", field: "WorkCount", categoryField: "Date", name: "Công việc", axis: "works", color: "#93b7f5", gap: .42 },
					{ type: "line", field: "TotalHours", categoryField: "Date", name: "Giờ công", axis: "hours", color: "#4f46e5", width: 2, markers: { visible: true, size: 4 } }
				],
				categoryAxis: {
					baseUnit: "days",
					labels: { format: "dd/MM", rotation: -45, font: "9px Inter", step: Math.max(1, Math.ceil(data.length / 12)) },
					majorGridLines: { visible: false }
				},
				valueAxes: [
					{ name: "works", min: 0, majorUnit: 1, labels: { format: "{0:n0}", font: "9px Inter" }, majorGridLines: { color: "#edf1f5" }, line: { visible: false } },
					{ name: "hours", min: 0, labels: { format: "{0:n1}", font: "9px Inter" }, majorGridLines: { visible: false }, line: { visible: false } }
				],
				tooltip: { visible: false }
			});
		}
		function applyDashboardDropDown(id, value) {
			var widget = $("#" + id).data("kendoDropDownList");
			if (!widget) return false;
			widget.value(value || "");
			return true;
		}
		window.filterDashboardPerson = function (id, name) {
			window.__statNguoiThucHienId = String(id || "");
			window.__statNguoiThucHienName = name || "Nhân sự";
			applyDashboardDropDown("FilterNguoiThucHienId", id);
			openPersonInsight(id, name);
			refreshGrid(0);
		};
		window.filterDashboardDepartment = function (id) {
			applyDashboardDropDown("PhongBanId", id);
			window.__statNguoiThucHienId = null;
			window.__statNguoiThucHienName = "";
			refreshGrid(0);
		};
		window.filterDashboardProject = function (id) {
			applyDashboardDropDown("FilterDuAnId", id);
			refreshGrid(0);
		};
		function renderPhanViecDashboard(data) {
			data = data || {};
			var summary = readValue(data, "Summary") || {};
			$("#wmDbTotalWorks").text(formatDashboardNumber(readValue(summary, "TotalWorks")));
			$("#wmDbTotalHours").text(formatDashboardNumber(readValue(summary, "TotalHours"), 2));
			$("#wmDbTotalPeople").text(formatDashboardNumber(readValue(summary, "TotalPeople")));
			$("#wmDbTotalProjects").text(formatDashboardNumber(readValue(summary, "TotalProjects")));
			$("#wmMyDepartmentCaption").text("Phòng: " + (readValue(summary, "MyDepartmentName") || "Chưa xác định"));
			/* Chỉ cảnh báo nhân sự thuộc phòng của người đăng nhập chưa có công việc. */
			var myDepartmentPeople = normalizeDashboardPeople(readValue(data, "MyDepartmentPeople"));
			var noWorkPeople = myDepartmentPeople.filter(function (item) {
				return item.WorkCount <= 0;
			}).map(function (item) {
				return item.FullName;
			});
			var $reminder = $("#wmPersonInsightReminder");
			$reminder.find("[data-reminder-toggle]").remove();
			var $reminderText = $reminder.children("span").first().addClass("text-truncate");
			if (noWorkPeople.length) {
				$reminder.removeClass("alert-success").addClass("alert-light");
				$reminderText.text(noWorkPeople.length + " nhân sự chưa có công việc: " + noWorkPeople.join(", ")).attr("title", noWorkPeople.join(", "));
				if (noWorkPeople.length > 3) {
					$("<button>", { type:"button", "class":"btn btn-link btn-sm p-0 ml-auto pl-2 flex-shrink-0", "data-reminder-toggle":"", text:"Xem đủ" }).on("click", function () {
						var expanded = !$reminderText.toggleClass("text-truncate").hasClass("text-truncate");
						$(this).text(expanded ? "Thu gọn" : "Xem đủ");
					}).appendTo($reminder);
				}
			} else {
				$reminder.removeClass("alert-light").addClass("alert-success");
				$reminderText.text("Tất cả nhân sự trong phòng đã được phân công công việc.").removeAttr("title");
			}
			var projectActivity = arrayValue(readValue(data, "Projects")).map(function (item) {
				var lastWorkDate = dashboardDate(
					readValue(item, "LastWorkDate") || readValue(item, "NgayPhatSinhGioCongGanNhat") ||
					readValue(item, "NgayGioCongGanNhat") || readValue(item, "LastTimeEntryDate")
				);
				return {
					Name: readValue(item, "Name") || "Chưa xác định dự án / hợp đồng",
					TotalHours: numberValue(readValue(item, "TotalHours")),
					LastWorkDate: lastWorkDate
				};
			});
			var maxProjectHours = projectActivity.length ? Math.max.apply(null, projectActivity.map(function (item) { return item.TotalHours; })) : 0;
			var topHoursProjects = maxProjectHours > 0 ? projectActivity.filter(function (item) { return item.TotalHours === maxProjectHours; }) : [];
			if (topHoursProjects.length) {
				$("#wmTopHoursProject").text(topHoursProjects.map(function (item) { return item.Name; }).join(", ")).attr("title", topHoursProjects.map(function (item) { return item.Name; }).join(", "));
				$("#wmTopHoursProjectMeta").text(formatDashboardNumber(maxProjectHours, 2) + " giờ công trong khoảng thời gian đã chọn");
			} else {
				$("#wmTopHoursProject").text("Chưa có dự án phát sinh giờ công").removeAttr("title");
				$("#wmTopHoursProjectMeta").text("Khoảng thời gian này chưa ghi nhận giờ công");
			}
			var staleProjects = projectActivity.filter(function (item) { return item.TotalHours <= 0; }).sort(function (a, b) {
				if (!a.LastWorkDate && b.LastWorkDate) return -1;
				if (a.LastWorkDate && !b.LastWorkDate) return 1;
				return (a.LastWorkDate ? a.LastWorkDate.getTime() : 0) - (b.LastWorkDate ? b.LastWorkDate.getTime() : 0);
			});
			if (staleProjects.length) {
				var oldestProject = staleProjects[0];
				$("#wmStaleProject").text(oldestProject.Name).attr("title", oldestProject.Name);
				$("#wmStaleProjectMeta").text(oldestProject.LastWorkDate
					? "Lần phát sinh gần nhất: " + kendo.toString(oldestProject.LastWorkDate, "dd/MM/yyyy")
					: "Chưa từng phát sinh hoặc chưa có ngày phát sinh gần nhất");
			} else {
				$("#wmStaleProject").text("Tất cả dự án đều có phát sinh giờ").removeAttr("title");
				$("#wmStaleProjectMeta").text("Không có dự án bằng 0 giờ trong khoảng thời gian này");
			}
			var overdueWarnings = warningRows(data, ["OverdueUnapproved", "OverdueWarnings", "OverduePending"]);
			var newPendingWarnings = warningRows(data, ["NewPendingApproval", "NewPendingWarnings", "NewPending"]);
			if (overdueWarnings !== null) renderWarningList("#wmOverdueWarningList", "#wmOverdueWarningCount", overdueWarnings, "overdue");
			if (newPendingWarnings !== null) renderWarningList("#wmNewPendingWarningList", "#wmNewPendingWarningCount", newPendingWarnings, "pending");
			scheduleDashboardCharts(data);
		}
		window.loadPhanViecDashboard = function (force) {
			/* Bảng điều hành đang ẩn: không gọi API, sẽ tải khi người dùng mở */
			if ($("#wmPersonInsight").hasClass("d-none")) return;
			var from = getDatePickerValue("FilterTuNgay");
			var to = getDatePickerValue("FilterDenNgay");
			var requestData = {
				TuNgay: from ? kendo.toString(from, "yyyy-MM-dd") : null,
				DenNgay: to ? kendo.toString(to, "yyyy-MM-dd") : null
			};
			var requestSignature = JSON.stringify(requestData);
			var now = Date.now();
			if (!force && dashboardInFlightSignature === requestSignature) return;
			if (!force && dashboardLastSignature === requestSignature && now - dashboardLastLoadedAt < dashboardCacheTtl) return;
			if (dashboardRequest && dashboardRequest.readyState !== 4) dashboardRequest.abort();
			dashboardInFlightSignature = requestSignature;
			$("#wmDashboardLoading").removeClass("d-none").attr("aria-hidden", "false");
			dashboardRequest = $.ajax({
				url: '/QuanLyCongViec/GetDashboardPhanViec',
				type: "POST",
				dataType: "json",
				data: requestData
			}).done(function (response) {
				if (!response || response.status === false || response.Status === false) {
					showDashboardEmpty("#wmChartAllPeople", response && (response.message || response.Message) || "Không tải được dashboard");
					return;
				}
				renderPhanViecDashboard(response.data || response.Data || {});
				dashboardLastSignature = requestSignature;
				dashboardLastLoadedAt = Date.now();
			}).fail(function (_, status) {
				if (status !== "abort") showDashboardEmpty("#wmChartAllPeople", "Lỗi kết nối khi tải dashboard");
			}).always(function () {
				if (dashboardInFlightSignature === requestSignature) dashboardInFlightSignature = null;
				$("#wmDashboardLoading").addClass("d-none").attr("aria-hidden", "true");
			});
		};
		window.schedulePhanViecDashboard = function (delay, force) {
			clearTimeout(window.__phanViecDashboardTimer);
			window.__phanViecDashboardTimer = setTimeout(function () { window.loadPhanViecDashboard(force === true); }, typeof delay === "number" ? delay : 160);
		};
		window.resizePhanViecDashboardCharts = function () {
			$("[id^='wmChart']").each(function () {
				var chart = $(this).data("kendoChart");
				if (chart) chart.resize(true);
			});
		};
		$(window).off("resize.phanViecDashboard").on("resize.phanViecDashboard", function () {
			clearTimeout(dashboardResizeTimer);
			dashboardResizeTimer = setTimeout(function () {
				window.resizePhanViecDashboardCharts();
			}, 160);
		});
	})(window, jQuery);

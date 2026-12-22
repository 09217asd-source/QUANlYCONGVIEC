	(function (window, $) {
		"use strict";
		var selectedWorkSummaryId = null;
		var selectedWorkSummaryIsMine = false;
		function workValue(item, names) {
			for (var i = 0; item && i < names.length; i++) {
				if (item[names[i]] !== undefined && item[names[i]] !== null && item[names[i]] !== "") return item[names[i]];
			}
			return null;
		}
		function workText(value, fallback) {
			value = value === null || value === undefined ? "" : $.trim(String(value));
			return value || fallback || "—";
		}
		function workDate(value) {
			if (!value) return "—";
			var date = value instanceof Date ? value : kendo.parseDate(value);
			return date ? kendo.toString(date, "dd/MM/yyyy") : workText(value);
		}
		function workNumber(value) {
			return value === null || value === undefined || value === "" ? "—" : kendo.toString(Number(value) || 0, "n2");
		}
		function workBoolean(value) {
			if (typeof value === "boolean") return value;
			if (typeof value === "number") return value === 1;
			value = $.trim(String(value === null || value === undefined ? "" : value)).toLowerCase();
			return value === "true" || value === "1";
		}
		function setSummaryText(selector, value, fallback) {
			$(selector).text(workText(value, fallback));
		}
		function renderSummaryAvatar(item) {
			var avatar = workValue(item, ["Avatar", "avatar"]);
			var person = workText(workValue(item, ["NguoiThucHien", "NguoiThucHienUser", "nguoiThucHien"]), "Chưa xác định");
			var $avatar = $("#wmWorkSummaryAvatar").empty();
			if (avatar) {
				$("<img>", { src: joinUrl(window.__HostBE, avatar), alt: person }).on("error", function () { this.onerror = null; this.src = window.__NoImg; }).appendTo($avatar);
			} else {
				$avatar.text(firstLetterSafe(person)).attr("style", avatarBgStyleFromUserName(person));
			}
		}
		window.openWorkSummary = function (event, id) {
			if (event) { event.preventDefault(); event.stopPropagation(); }
			if (window.WorkHistory) WorkHistory.rememberAction(id, "summary");
			var grid = $("#gridData").data("kendoGrid");
			var item = grid && grid.dataSource ? grid.dataSource.get(id) : null;
			if (!item && window.__ganttItems) item = window.__ganttItems[id];
			if (!item && grid) {
				var $row = $(event && event.currentTarget).closest("tr");
				item = $row.length ? grid.dataItem($row) : null;
			}
			if (!item) { showErrorNotify("Không tìm thấy dữ liệu công việc."); return; }
			selectedWorkSummaryId = workValue(item, ["Id", "id"]);
			var performerId = workText(workValue(item, ["NguoiThucHienId", "nguoiThucHienId"]), "").toLowerCase();
			var currentUserId = workText(window.__myId, "").toLowerCase();
			var performerUser = workText(workValue(item, ["NguoiThucHienUser", "UserName", "nguoiThucHienUser"]), "").toLowerCase();
			var currentUserName = workText(window.__meUser, "").toLowerCase();
			selectedWorkSummaryIsMine = !!((performerId && currentUserId && performerId === currentUserId) || (!performerId && performerUser && currentUserName && performerUser === currentUserName));
			var isConfirmed = workBoolean(workValue(item, ["IsXacNhan", "isXacNhan"]));
			var person = workValue(item, ["NguoiThucHien", "NguoiThucHienUser", "nguoiThucHien"]);
			var actualHours = workValue(item, ["TongThoiGianThucHien", "tongThoiGianThucHien"]);
			var expectedHours = workValue(item, ["GioCongDuKien", "gioCongDuKien"]);
			var result = workValue(item, ["KetQuaCongViec", "ketQuaCongViec"]);
			var note = workValue(item, ["GhiChu", "ghiChu"]);
			renderSummaryAvatar(item);
			setSummaryText("#wmWorkSummaryPerson", person, "Chưa xác định người thực hiện");
			setSummaryText("#wmWorkSummaryTitle", workValue(item, ["TenCongViec", "tenCongViec"]), "Chưa có tên công việc");
			setSummaryText("#wmWorkSummaryStatus", workValue(item, ["TinhTrangCV", "TrangThaiCV", "tinhTrangCV"]), "Chưa xác định trạng thái");
			setSummaryText("#wmWorkSummaryProject", workValue(item, ["DuAn", "duAn"]));
			setSummaryText("#wmWorkSummaryPhase", workValue(item, ["GiaiDoan", "giaiDoan"]));
			$("#wmWorkSummaryHours").text(workNumber(actualHours) + " / " + workNumber(expectedHours));
			$("#wmWorkSummaryStart").text(workDate(workValue(item, ["DuKienTuNgay", "duKienTuNgay"])));
			$("#wmWorkSummaryTeam").text(workText(workValue(item, ["SoCongViecCon", "soCongViecCon", "CountViecCon", "countViecCon"]), "0") + " việc con / " + workText(workValue(item, ["TongNSTH", "tongNSTH"]), "0") + " nhân sự");
			setSummaryText("#wmWorkSummaryAction", workValue(item, ["ActionText", "TinhTrangXuLy", "GiaiDoan", "actionText"]), "Chưa có thông tin xử lý");
			$("#wmWorkSummaryReport").text(result || note ? (result ? "Kết quả: " + result : "") + (result && note ? "\n" : "") + (note ? "Ghi chú: " + note : "") : "Chưa có nội dung báo cáo.").css("white-space", "pre-line");
			var $editButton = $("#wmWorkSummaryEditButton");
			$("#wmWorkSummaryDeleteButton").toggle(wmCanDeleteWork(item));
			$editButton.toggle(window.__isCapNhat !== false);
			if (isConfirmed || selectedWorkSummaryIsMine) {
				$editButton.removeClass("btn-warning btn-success btn-info").addClass("btn-primary").html('<i class="fas fa-user-edit mr-1"></i><span>Cập nhật</span>').attr("title", "Cập nhật công việc");
			} else {
				$editButton.removeClass("btn-primary btn-warning btn-info").addClass("btn-success").html('<i class="fas fa-check-circle mr-1"></i><span>Duyệt công việc</span>').attr("title", "Duyệt công việc của nhân sự");
			}
			$("#wmWorkSummaryLayer").modal("show");
			setTimeout(function () { $("#wmWorkSummaryLayer .close").trigger("focus"); }, 360);
		};
		window.closeWorkSummary = function () {
			$("#wmWorkSummaryLayer").modal("hide");
		};
		window.openSelectedWorkDetail = function () {
			if (!selectedWorkSummaryId) return;
			closeWorkSummary();
			xemThongTinCongViecNew(selectedWorkSummaryId);
		};
		window.deleteSelectedWork = function () {
			if (!selectedWorkSummaryId) return;
			var id = selectedWorkSummaryId;
			closeWorkSummary();
			if (typeof window.xoaThongTinNew !== "function") { showErrorNotify("Không tìm thấy hàm xóa công việc."); return; }
			window.xoaThongTinNew(id);
		};
		window.handleSelectedWorkAction = function () {
			if (!selectedWorkSummaryId) return;
			var id = selectedWorkSummaryId;
			closeWorkSummary();
			if (typeof window.suaThongTin !== "function") { showErrorNotify("Không tìm thấy hàm cập nhật công việc."); return; }
			window.suaThongTinNew(id);
		};
		$(document).off("keydown.wmWorkSummary").on("keydown.wmWorkSummary", function (event) {
			if (event.key === "Escape" && $("#wmWorkSummaryLayer").hasClass("show")) closeWorkSummary();
		});
	})(window, jQuery);

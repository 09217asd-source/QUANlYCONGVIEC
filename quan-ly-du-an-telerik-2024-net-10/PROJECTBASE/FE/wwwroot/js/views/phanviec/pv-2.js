	function clamp(n,min,max){return Math.max(min,Math.min(max,n))}
	function firstLetterSafe(value){value=(value||"").toString().trim();return value?value.charAt(0).toUpperCase():"?"}
	// Một bảng màu trạng thái dùng chung cho nút thao tác và badge trong grid.
	function wmGridStatusStyle(item) {
		if (!item.IsXacNhan) return { tone: "warning", icon: "far fa-clock", label: "Chưa xác nhận" };
		var styles = {
			1: { tone: "secondary", icon: "fas fa-plus-circle", label: "Mới" },
			2: { tone: "primary", icon: "fas fa-user-tag", label: "Đã giao" },
			3: { tone: "primary", icon: "fas fa-spinner", label: "Đang làm" },
			4: { tone: "info", icon: "fas fa-user-check", label: "Chờ test" },
			5: { tone: "warning", icon: "far fa-clock", label: "Chờ xác nhận" },
			6: { tone: "success", icon: "fas fa-check-circle", label: "Hoàn thành" },
			7: { tone: "danger", icon: "fas fa-exclamation-circle", label: "Lỗi" },
			8: { tone: "warning", icon: "fas fa-tools", label: "Sửa lỗi" }
		};
		var style = styles[Number(item.TrangThaiId)] || { tone: "secondary", icon: "fas fa-circle", label: "Chưa xác định" };
		return { tone: style.tone, icon: style.icon, label: item.TinhTrangCV || style.label };
	}
	function avoidRedHue(h,avoidDeg){h=((h%360)+360)%360;var avoid=clamp(avoidDeg||18,10,35);if(h<=avoid||h>=360-avoid)h=avoid+25;return h}
	function avatarBgStyleFromUserName(value){value=(value||"").toString().trim();var hash=0;for(var i=0;i<value.length;i++)hash=value.charCodeAt(i)+((hash<<5)-hash);hash=Math.abs(hash);var h=avoidRedHue(hash%360,22),h2=avoidRedHue((h+18)%360,22),s=46+(hash%12),l=52+(hash%8);return"background:linear-gradient(135deg,hsl("+h+","+s+"%,"+l+"%),hsl("+h2+","+clamp(s-6,35,60)+"%,"+clamp(l-6,42,62)+"%));"}
	function joinUrl(base,path){base=(base||"").toString().replace(/\/+$/ ,"");path=(path||"").toString().trim();if(!path||/(^|\/)(no-image|noimage|default-avatar)\.[a-z0-9]+(?:[?#].*)?$/i.test(path))return window.__NoImg;if(/^http:\/\//i.test(path)&&window.location.protocol==="https:"){var insecure=normalizeSecureUrl(path);return insecure||window.__NoImg}if(/^https?:\/\//i.test(path))return path;if(window.__HostBEBlocked)return window.__NoImg;path=path.replace(/^\/+/ ,"");var url=base?normalizeSecureUrl(base+"/"+path):new URL("/"+path,window.location.origin).toString();return url||window.__NoImg}
	function showModalResponsive(url){showModal(url,$(window).width()<1024?"full":"lg")}
	function xemThongTinCongViecNew(id){if(id){WorkHistory.rememberAction(id,"view");showModalResponsive('/QuanLyCongViec/ShowViewPopup?id='+id+'&IsDashboard=true')}}
	function xemThongTinNew(id){if(id){try{WorkHistory.rememberAction(id,"detail")}catch(e){}showModal('/QuanLyCongViec/ShowViewPopup?id='+encodeURIComponent(id),"lx")}}	/* 12/12/2026: action ShowDetailPopup không tồn tại (404 «lỗi tải công việc») → dùng ShowViewPopup như Index.cshtml */
	function xemLichSuCongViecNew(id){if(id){WorkHistory.rememberAction(id,"history");showModalResponsive('/QuanLyCongViec/ShowWorkHistory?id='+id+'&IsDashboard=true')}}
	function getKendoValue(id,widgetName){var widget=$("#"+id).data(widgetName);return widget?widget.value():""}
	function getDatePickerValue(id){var picker=$("#"+id).data("kendoDatePicker");return picker?picker.value():null}
	function wmOpenDuAnThamGiaById(element) {
		if (window.event && window.event.stopPropagation) window.event.stopPropagation();
		var id = (element.getAttribute("data-duan-id") || "").trim();
		if (!id) { if (window.toastr) toastr.warning("Công việc chưa có dự án."); return; }
		var project = { Id: id, TenDuAn: (element.textContent || "").trim() };
		window.__pmPendingProject = project;
		if (typeof window.openDuAnThamGia === "function") {
			window.openDuAnThamGia(id);
			window.setTimeout(function () {
				if (window.__pmPendingProject && typeof window.pmOpenProjectById === "function" && $("#pmWorkspaceDetailPane").length) {
					window.pmOpenProjectById(id, project.TenDuAn);
				}
			}, 0);
		} else if (window.toastr) toastr.error("Không tìm thấy hàm mở Dự án tham gia.");
	}
	/* ===== BỘ LỌC DÙNG CHUNG =====
	   wmBaseFilter(): bộ lọc người dùng chọn (khoảng ngày, phòng, dự án/cây, người, trạng thái, tìm kiếm…), KHÔNG phụ thuộc tab.
	   wmTabFilter(tab): bộ lọc + quy tắc của từng tab. Lưới và số trên tab cùng gọi hàm này → số luôn khớp danh sách. */
	function wmBaseFilter(){var from=getDatePickerValue("FilterTuNgay"),to=getDatePickerValue("FilterDenNgay");return{Id:null,CongViecId:null,PhongBanId:getKendoValue("PhongBanId","kendoDropDownList"),DuAnId:window.__treeDuAnId||getKendoValue("FilterDuAnId","kendoDropDownList"),GiaiDoanId:getKendoValue("FilterGiaiDoanId","kendoDropDownList"),CongViecTrongGiaiDoanId:getKendoValue("FilterCongViecTrongGiaiDoanId","kendoDropDownList"),TrangThaiId:getKendoValue("FilterTrangThaiId","kendoDropDownList"),NguoiThucHienId:window.__statNguoiThucHienId||getKendoValue("FilterNguoiThucHienId","kendoDropDownList"),NguoiKiemTraId:getKendoValue("FilterNguoiKiemTraId","kendoDropDownList"),AssignTo:getKendoValue("FilterAssignToId","kendoDropDownList"),TuNgay:from?from.toJSON():null,DenNgay:to?to.toJSON():null,TextSearch:$.trim($("#TextSearch").val()),IsLanhDao:null,IsXacNhan:null}}
	function wmTabFilter(tab,base){
		var p=$.extend({},base||wmBaseFilter());
		/* 01/12/2026 — tab theo định nghĩa nghiệp vụ, lọc HOÀN TOÀN ở máy chủ (SP _Paging_V3 (tham số Tab) + DemTab cùng quy tắc):
		   Việc đến = chưa xong, AssignTo là tôi · Chờ xác nhận = chưa xác nhận, của nhân viên tôi / tôi kiểm tra / AssignTo tôi ·
		   Theo dõi = chưa xong, của tôi + nhân viên tôi / tôi thực hiện, kiểm tra, AssignTo · Tra cứu = như Theo dõi, mọi trạng thái.
		   Bộ lọc chung (ngày, dự án, người, trạng thái, tìm kiếm) áp thêm; không lọc lại ở trình duyệt. */
		var TAB={assigned:"viecden",choduyet:"choxacnhan",dangxuly:"theodoi",all:"tracuu",hoanthanh:"hoanthanh",mytasks:"canhan",chuaxacdinh:"chuaxacdinh"};
		p.Tab=TAB[tab]||"tracuu";p.IsLanhDao=null;p.IsXacNhan=null;
		// Bộ lọc người (thực hiện / kiểm tra / AssignTo) GIỮ NGUYÊN cho mọi tab — số trên tab (DemTab) cũng áp đúng các bộ lọc này.
		if(tab==="assigned"){
			// Thẻ "Việc chuyển đến tôi": bấm 1 người thực hiện → lọc theo người đó (máy chủ)
			var ip=window.__incomingPersonId;if(ip&&ip!=="__none__")p.NguoiThucHienId=ip;else if(ip==="__none__")p.ChuaXacDinh=true;}
		if(tab==="chuaxacdinh")p.ChuaXacDinh=true;else if(tab!=="assigned")p.ChuaXacDinh=false;
		return p;
	}
	function gridDataFilter(){var p=wmTabFilter(window.__currentStatusTab);p.Id=window.__warningWorkId;p.CongViecId=window.__warningWorkId;if(window.__currentStatusTab==="assigned")p.wmIncomingPersonId=window.__incomingPersonId||null;return p}
	function getDateFilterData(){var from=getDatePickerValue("FilterTuNgay"),to=getDatePickerValue("FilterDenNgay");return{TuNgay:from?from.toJSON():null,DenNgay:to?to.toJSON():null}}
	function FilterPhongBanData(){return getDateFilterData()}
	function FilterNguoiThucHienData(){var data=getDateFilterData();data.PhongBanId=getKendoValue("PhongBanId","kendoDropDownList");return data}
	function FilterTrangThaiData(){var data=getDateFilterData();data.NguoiThucHienId=getKendoValue("FilterNguoiThucHienId","kendoDropDownList");return data}
	function congViecGiaiDoanData(){return{DuAnId:getKendoValue("FilterDuAnId","kendoDropDownList"),GiaiDoanId:getKendoValue("FilterGiaiDoanId","kendoDropDownList")}}
	function setGridLoadingPercent(value){value=Math.max(0,Math.min(100,Number(value)||0));$("#wmGridProgressBar").css("width",value+"%");$("#wmGridProgressPercent").text(Math.round(value)+"%")}
	function beginGridLoading(){clearInterval(window.__gridProgressTimer);var grid=$("#gridData").data("kendoGrid");if(grid){try{grid.clearSelection()}catch(e){}$("#gridData tbody").empty()}setGridLoadingPercent(5);$("#wmGridProgress").removeClass("d-none").attr("aria-hidden","false");var current=5;window.__gridProgressTimer=setInterval(function(){current=Math.min(92,current+(current<50?8:current<76?4:2));setGridLoadingPercent(current)},140)}
	function endGridLoading(){clearInterval(window.__gridProgressTimer);setGridLoadingPercent(100);setTimeout(function(){$("#wmGridProgress").addClass("d-none").attr("aria-hidden","true")},100)}
	function onGridDataBinding_Combined(e){beginGridLoading();if(window.xoFunc&&typeof xoFunc.onDataBindingGrid==="function")xoFunc.onDataBindingGrid(e)}
	function onGridError_Combined(e){endGridLoading();if(window.xoFunc&&typeof xoFunc.onErrorGrid==="function")xoFunc.onErrorGrid(e)}
	/* 06/12/2026 — mở trang lần đầu (chưa lưu tab): đợi số đếm tab (1 request DemTab) rồi tải danh sách MỘT lần theo tab đầu có việc.
	   Trước: tải «Tra cứu» (tab active trong HTML) xong mới chọn tab có việc rồi tải lại → 2 lần GetListPhanViec. Quá 5 giây chưa có số → tải tab hiện tại. */
	function wmChoTabMacDinh(){if(window.__defaultStatusTabSelected)return false;window.__choTaiLuoi=true;if(window.__statusStatisticsLoaded){selectDefaultStatusTabWithData();return true}if(!window.__choTaiLuoiHet){beginGridLoading();window.__choTaiLuoiHet=setTimeout(function(){if(window.__defaultStatusTabSelected)return;window.__defaultStatusTabSelected=true;window.__choTaiLuoi=false;applyStatusTab(window.__currentStatusTab||"all",{reloadGrid:true,persist:false})},5000)}return true}
	/* 13/12/2026 TỐC ĐỘ: QLCV mở mặc định tab «Xử lý nhanh» (hoặc tab khác) thì nội dung «Công việc» đang ẩn → KHÔNG nạp lưới + số đếm tab;
	   bấm lại tab «Công việc» mới nạp (MutationObserver lớp sb-tabmo). window.__qlcvMoNhanh do Index.cshtml đặt sớm, trước khi tab mở. */
	function pvDangAn(){var p=document.getElementById("workManagementPage");if(!p)return false;return /(^|\s)sb-tabmo(\s|$)/.test(p.className)||window.__qlcvMoNhanh===true}
	window.pvTiepTuc=function(){if(pvDangAn())return;var l=window.__pvHoanLuoi,d=window.__pvHoanDem;window.__pvHoanLuoi=window.__pvHoanDem=false;if(d)scheduleThongKeXuLyCongViec(0,true);if(l)reloadGridNow()};
	(function(){var p=document.getElementById("workManagementPage");if(!p||!window.MutationObserver)return;new MutationObserver(function(){if(window.__pvHoanLuoi||window.__pvHoanDem)window.pvTiepTuc()}).observe(p,{attributes:true,attributeFilter:["class"]})})();
	function reloadGridNow(){if(pvDangAn()){window.__pvHoanLuoi=true;return}if(wmChoTabMacDinh())return;if(window.__workViewMode==="gantt"){reloadWorkGantt(true);return}var grid=$("#gridData").data("kendoGrid");if(!grid)return;if(grid.dataSource.page()===1)grid.dataSource.read();else grid.dataSource.page(1)}
	window.__sidebarPeopleCache = Object.create(null);
	function syncSidebarPerson() {
		var card = document.getElementById("wmSidebarPerson");
		if (!card) return;
		var ddl = $("#FilterNguoiThucHienId").data("kendoDropDownList");
		var id = String(window.__statNguoiThucHienId || (ddl && ddl.value()) || "");
		card.hidden = !id;
		if (!id) return;
		var grid = $("#gridData").data("kendoGrid");
		var rows = grid && grid.dataSource ? grid.dataSource.data() : [];
		for (var i = 0; i < rows.length; i++) {
			var row = rows[i], personId = String(row.NguoiThucHienId || "");
			if (!personId) continue;
			var previous = window.__sidebarPeopleCache[personId] || {};
			window.__sidebarPeopleCache[personId] = {
				name: row.NguoiThucHien || row.NguoiThucHienUser || previous.name || "",
				avatar: row.AnhDaiDien || row.Avatar || previous.avatar || "",
				meta: row.TenPhongBan || previous.meta || ""
			};
		}
		var person = window.__sidebarPeopleCache[id] || {};
		var selected = ddl && String(ddl.value()) === id && ddl.dataItem ? ddl.dataItem() : null;
		var name = person.name || window.__statNguoiThucHienName || (selected && selected.Text) || "Nhân sự";
		var photo = person.avatar || (selected && (selected.AnhDaiDien || selected.Avatar)) || "";
		var initials = name.trim().split(/\s+/).slice(-2).map(function (part) { return part.charAt(0); }).join("").toUpperCase();
		$("#wmSidebarPersonName").text(name);
		$("#wmSidebarAvatarFallback").text(initials || "?");
		var meta = person.meta || "";
		$("#wmSidebarPersonMeta").text(meta).prop("hidden", !meta);
		var from = getDatePickerValue("FilterTuNgay"), to = getDatePickerValue("FilterDenNgay");
		$("#wmSidebarPeriod").text([from && kendo.toString(from,"dd/MM/yyyy"),to && kendo.toString(to,"dd/MM/yyyy")].filter(Boolean).join(" – "));
		var img = document.getElementById("wmSidebarAvatarImage"), fallback = document.getElementById("wmSidebarAvatarFallback");
		var url = photo ? joinUrl(window.__HostBE,photo) : "";
		card.title = name;
		if (!url || url === window.__NoImg) { img.hidden = true; img.removeAttribute("src"); fallback.hidden = false; return; }
		if (img.dataset.personId === id && img.getAttribute("src") === url) return;
		img.dataset.personId = id;
		img.hidden = true; fallback.hidden = false;
		img.alt = "Ảnh đại diện của " + name;
		img.onload = function () { img.hidden = false; fallback.hidden = true; };
		img.onerror = function () { img.hidden = true; fallback.hidden = false; };
		img.src = url;
	}
	// Header xử lý debounce và request đang chạy; tuyệt đối không tự mở cửa sổ.
	function wmNotifyWorkChanged() {
		if (typeof window.sbPersonalRefreshAfterMutation === "function")
			window.sbPersonalRefreshAfterMutation();
	}
	window.wmNotifyWorkChanged = wmNotifyWorkChanged;

	// Snapshot toàn kỳ từ cùng API với bộ đếm Header; không bị giới hạn bởi
	// phân trang hoặc bộ lọc thời gian của Grid.
	function wmRenderIncomingSenders(data) {
		var $list = $("#wmIncomingSenderList");
		if (!$list.length || !data) return;
		var raw = data.AssignToSendersJson != null ? data.AssignToSendersJson : data.assignToSendersJson;
		var total = data.TongAssignTo != null ? data.TongAssignTo : data.tongAssignTo;
		var rows;
		try { rows = typeof raw === "string" ? JSON.parse(raw) : raw; } catch (_) { rows = null; }
		$("#wmIncomingTotal").text(total == null ? "—" : total);
		$("#wmIncomingPeople").text("—");
		$list.empty();
		if (!Array.isArray(rows)) {
			$list.append($("<div>", { class: "text-muted small" }).text("Chưa có dữ liệu người chuyển từ API."));
			return;
		}
		if (!rows.length) {
			$("#wmIncomingPeople").text(0);
			$list.append($("<div>", { class: "text-success small py-2" }).text("Không có việc đang chuyển đến."));
			return;
		}
		rows = rows.slice().sort(function(a,b){ return Number(b.SoViec || b.soViec || 0) - Number(a.SoViec || a.soViec || 0); });
		$("#wmIncomingPeople").text(rows.length);
		var max = rows.reduce(function(m,r){return Math.max(m,Number(r.SoViec || r.soViec || 0));},0);
		rows.forEach(function (item) {
			var name = String(item.HoTen || item.hoTen || "Chưa xác định");
			var count = Number(item.SoViec != null ? item.SoViec : item.soViec) || 0;
			var hasId = Object.prototype.hasOwnProperty.call(item,"NguoiThucHienId") || Object.prototype.hasOwnProperty.call(item,"nguoiThucHienId");
			var id = wmIncomingPersonKey(item.NguoiThucHienId != null ? item.NguoiThucHienId : item.nguoiThucHienId);
			var $tile = personTile({id:id,name:name,count:count},max,"warning","Lọc việc đến từ "+name,function(){wmFilterIncomingPerson(id,name);});
			var active = window.__currentStatusTab==="assigned" && window.__incomingPersonId===id;
			$tile.find("button").toggleClass("active",active).attr("aria-pressed",String(active)).prop("disabled",!hasId);
			$list.append($tile);
		});
	}
	function wmIncomingPersonKey(value) {
		var id=String(value == null ? "" : value).trim().toLowerCase();
		return !id || id==="00000000-0000-0000-0000-000000000000" ? "__none__" : id;
	}
	function wmMatchesIncomingPerson(item, key) {
		if (!key) return true;
		if (!item || !("NguoiThucHienId" in item || "nguoiThucHienId" in item)) return false;
		return wmIncomingPersonKey(item.NguoiThucHienId != null ? item.NguoiThucHienId : item.nguoiThucHienId)===key;
	}
	function wmClearIncomingSelection() {
		window.__incomingPersonId=null;
		window.__incomingPersonName="";
		$("#wmIncomingSenderList button").removeClass("active").attr("aria-pressed","false");
		$("#wmIncomingSelected").addClass("d-none").text("");
	}
	function wmFilterIncomingPerson(id,name) {
		var next = window.__currentStatusTab==="assigned" && window.__incomingPersonId===id ? null : id;
		wmClearIncomingSelection();
		// Các số liệu ở thẻ là toàn kỳ, nên mở Grid cùng phạm vi.
		["FilterTuNgay","FilterDenNgay"].forEach(function(k){var p=$("#"+k).data("kendoDatePicker");if(p)p.value(null);});
		["PhongBanId","FilterDuAnId","FilterGiaiDoanId","FilterCongViecTrongGiaiDoanId","FilterTrangThaiId","FilterNguoiThucHienId","FilterNguoiKiemTraId","FilterAssignToId"].forEach(function(k){var d=$("#"+k).data("kendoDropDownList");if(d)d.value("");});
		window.__warningWorkId=null; window.__treeDuAnId=null; window.__treeDuAnName="";
		window.__statNguoiThucHienId=null; window.__statNguoiThucHienName="";
		$("#TextSearch").val("");
		$("#pendingPeopleList .btn,#workloadPeopleList .btn").removeClass("active");
		window.__incomingPersonId=next; window.__incomingPersonName=next?name:"";
		window.__defaultStatusTabSelected=true;
		applyStatusTab("assigned",{reloadGrid:false,persist:true,keepIncoming:true});
		updateTopbarDateRange(); syncQuickSearchState(false);
		$("#wmIncomingSelected").toggleClass("d-none",!next).text(next?"Đang lọc: "+name:"");
		wmRenderIncomingSenders(window.sbPersonalLatestData);
		switchWorkView("grid");
	}
	$(document).off("sb:personalStatsUpdated.wmIncoming").on("sb:personalStatsUpdated.wmIncoming", function (_, data) { wmRenderIncomingSenders(data); });
	$(function () { wmRenderIncomingSenders(window.sbPersonalLatestData); });

	// Các popup thêm/sửa/xóa/duyệt nằm ngoài partial, nhưng dùng chung AJAX.
	// Bắt thành công nghiệp vụ, bỏ qua GET, đọc danh sách, thống kê, export.
	function wmIsSuccessfulWorkMutation(settings, response) {
		if (!settings || !response || typeof response !== "object") return false;
		var method = String(settings.type || settings.method || "GET").toUpperCase();
		if (!/^(POST|PUT|PATCH|DELETE)$/.test(method)) return false;
		var url;
		try { url = new URL(settings.url, window.location.href); } catch (_) { return false; }
		if (url.origin !== window.location.origin) return false;
		var parts = url.pathname.toLowerCase().split("/").filter(Boolean);
		var controllerIndex = parts.findIndex(function (part) { return /^(quanlycongviec[a-z0-9]*|congviecchitiet[a-z0-9]*)$/.test(part); });
		if (controllerIndex < 0) return false;
		var action = parts[controllerIndex + 1] || "";
		if (!action || /^(get|show|list|read|search|filter|export|view|thongke|dashboard|combobox|kiemtra)/.test(action)) return false;
		var flags = [response.IsSuccess, response.isSuccess, response.Success, response.success, response.Status, response.status];
		if (flags.some(function (value) { return value === false; }) || response.Error === true || response.error === true) return false;
		return flags.some(function (value) { return value === true; }) || response.Error === false || response.error === false;
	}
	$(document).off("ajaxSuccess.wmHeaderReload").on("ajaxSuccess.wmHeaderReload", function (_, xhr, settings, response) {
		if (!$("#wmRefinedView").length) return;
		if (wmIsSuccessfulWorkMutation(settings, response || xhr.responseJSON)) wmNotifyWorkChanged();
	});

	function refreshGrid(delay) {
		syncSidebarPerson();
		clearTimeout(window.__gridReloadTimer);
		window.__gridReloadTimer = setTimeout(reloadGridNow, typeof delay === "number" ? delay : 150);
		// Tương thích callback refreshGrid() của popup cũ; các bộ lọc nội bộ
		// đều truyền delay nên không cần gọi lại thống kê Header.
		if (arguments.length === 0) wmNotifyWorkChanged();
	}
	function workGanttDate(item,names){for(var i=0;i<names.length;i++){var value=item[names[i]];if(value){var date=kendo.parseDate(value);if(date&&!isNaN(date.getTime()))return date}}return null}
	function workGanttDayStart(value){return new Date(value.getFullYear(),value.getMonth(),value.getDate())}
	var workGantt=null;
	function renderWorkGantt(rows){
		var tu=getDatePickerValue("FilterTuNgay"),den=getDatePickerValue("FilterDenNgay"),min=tu&&workGanttDayStart(tu),max=den&&workGanttDayStart(den);
		if(min&&max&&min>max){var doi=min;min=max;max=doi}
		rows=$.grep(rows||[],function(item){var ps=workGanttDate(item,["DuKienTuNgay","TuNgay","NgayBatDau"]),pe=workGanttDate(item,["DuKienDenNgay","DenNgay","NgayKetThuc"]);ps=ps||pe;pe=pe||ps;return ps&&pe&&(!min||workGanttDayStart(pe)>=min)&&(!max||workGanttDayStart(ps)<=max)});
		window.__ganttItems={};$.each(rows,function(_,item){if(item.Id)window.__ganttItems[item.Id]=item});
		if(!workGantt||!$("#workGanttBody .gt").length)workGantt=sbGantt($("#workGanttBody"),{ma:"ganttViec",donVi:"việc",trong:"Không có công việc trong khoảng lọc",chieuCao:function(){return window.wmTaskBodyHeight?wmTaskBodyHeight():0},
			/* 04/12/2026: nhóm Gantt = «Nhóm theo» của danh sách (gom ở máy chủ, cùng tên / thứ tự / tổng nhóm); Giai đoạn chỉ có trên Gantt */
			nhom:$.map([["duan","Dự án"],["nguoi","Người thực hiện"],["tt","Trạng thái"],["han","Hạn"]],function(n){return[[n[0],n[1],function(x){return window.sbPvNhom&&x.Goc?sbPvNhom.ten(x.Goc,n[0]):(n[0]==="duan"?x.DuAn:n[0]==="nguoi"?x.Nguoi:"")},"goc",function(x){return window.sbPvNhom&&x.Goc?sbPvNhom.tong(x.Goc,n[0]):null}]]}).concat([["gd","Giai đoạn",function(x){return x.GiaiDoan||"Chưa có giai đoạn"}]]),
			doiNhom:function(v){if(v==="gd"||!window.sbPvNhom)return true;return !sbPvNhom.dat(v)},
			nut:function(){return[["Xem công việc",function(x,e){openWorkSummary(e,x.Id)},true]]}});
		window.wmGanttCao=function(){if(workGantt&&$("#workGanttBody").is(":visible"))workGantt.ve()};
		var lnNhom=window.__nhomTheo||"";if(lnNhom||workGantt.nhom()!=="gd")workGantt.nhom(lnNhom);
		workGantt.dat($.map(rows,function(item){return{Id:item.Id,Ten:item.TenCongViec||"Chưa có tên công việc",Phu:item.NguoiThucHien||"Chưa phân công",Tu:workGanttDate(item,["DuKienTuNgay","TuNgay","NgayBatDau"]),Den:workGanttDate(item,["DuKienDenNgay","DenNgay","NgayKetThuc"]),TtTu:workGanttDate(item,["ThucTeTuNgay","NgayThucTeBatDau","ActualStart"]),TtDen:workGanttDate(item,["ThucTeDenNgay","NgayThucTeKetThuc","ActualEnd","NgayHoanThanh"]),PhanTram:item.TienDo,Xong:item.TrangThaiId===6,DuAn:item.DuAn,Nguoi:item.NguoiThucHien,GiaiDoan:item.GiaiDoan,Goc:item,Dong:[["project-diagram",item.DuAn],["user",item.NguoiThucHien],["layer-group",item.GiaiDoan],["info-circle",item.TrangThai]]}}),min&&max?[min,max]:null);
	}
	function gridRowsForGantt(grid){if(!grid||!grid.dataSource)return[];var rows=grid.dataSource.view();return $.map(rows||[],function(item){return item&&typeof item.toJSON==="function"?item.toJSON():item})}
	function reloadWorkGantt(forceReload){if(wmChoTabMacDinh())return;var grid=$("#gridData").data("kendoGrid");if(!grid)return;var dataSource=grid.dataSource;if(window.__gridPageSizeBeforeGantt===null)window.__gridPageSizeBeforeGantt=dataSource.pageSize();if(dataSource.pageSize()!==2000){dataSource.pageSize(2000);return}var hasData=dataSource.data().length>0;if(forceReload||!hasData){if(dataSource.page()===1)dataSource.read();else dataSource.page(1);return}renderWorkGantt(gridRowsForGantt(grid))}
	function restoreGridPageSize(){var grid=$("#gridData").data("kendoGrid"),pageSize=window.__gridPageSizeBeforeGantt;if(!grid||!pageSize)return false;window.__gridPageSizeBeforeGantt=null;if(grid.dataSource.pageSize()===pageSize)return false;grid.dataSource.pageSize(pageSize);return true}
	function switchWorkView(mode){
		mode=["grid","gantt"].indexOf(mode)>=0?mode:"grid";
		window.__workViewMode=mode;
		localStorage.setItem("workView:mode",mode);
		var isGrid=mode==="grid",isGantt=mode==="gantt";
		$("#wmGridView").toggleClass("d-none",!isGrid).attr("aria-hidden",isGrid?"false":"true");
		$("#wmGanttView").toggleClass("d-none",!isGantt).attr("aria-hidden",isGantt?"false":"true");
		$("#wmViewSwitch .btn").removeClass("active").attr({"aria-pressed":"false","aria-selected":"false"});
		$(isGrid?"#wmViewGridButton":"#wmViewGanttButton").addClass("active").attr({"aria-pressed":"true","aria-selected":"true"});
		if(isGantt)reloadWorkGantt(false);else if(!restoreGridPageSize())reloadGridNow();
		syncPersonInsightHeight();
		if (typeof window.wmSyncLayoutHeight === "function") window.wmSyncLayoutHeight();
	}
	function onGridChange(){var grid=$("#gridData").data("kendoGrid"),selected=grid?grid.selectedKeyNames():[];$("#btnXoaThongTin").toggle(!!(selected&&selected.length));if(window.WorkHistory)WorkHistory.rememberSelection(grid)}
	function onGridDataBoundHideHeader(e){if(e.sender.dataSource.total()===0)e.sender.thead.hide();else e.sender.thead.show()}
	function isConfirmedProcessingWork(item) {
		if (!item || Number(item.TrangThaiId) === 6) return false;
		var confirmed = item.IsXacNhan;
		return confirmed === true || confirmed === 1 || String(confirmed).toLowerCase() === "true";
	}
	function wmCreatedAfterPlannedStart(item) {
		function parse(value) {
			if (value == null || value === "") return null;
			var date = value instanceof Date ? value : kendo.parseDate(value);
			if (!date && typeof value === "string") {
				var match = /\/Date\((-?\d+)(?:[+-]\d{4})?\)\//.exec(value);
				if (match) date = new Date(Number(match[1]));
			}
			return date && !isNaN(date.getTime()) ? date : null;
		}
		var created = parse(item.NgayTao), planned = parse(item.DuKienTuNgay);
		return !!created && !!planned && created.getTime() > planned.getTime();
	}
	function wmFormatGridDate(value) {
		if (value == null || value === "") return "";
		var date = value instanceof Date ? value : kendo.parseDate(value);
		if (!date && typeof value === "string") {
			var match = /\/Date\((-?\d+)(?:[+-]\d{4})?\)\//.exec(value);
			if (match) date = new Date(Number(match[1]));
		}
		if (!date || isNaN(date.getTime())) return "";
		var weekdays = ["Chủ Nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"];
		return weekdays[date.getDay()] + ", " + kendo.toString(date, "dd/MM/yyyy");
	}
	function wmWorkMissingReviewer(item) {
		var id = item && item.NguoiKiemTraId;
		if (id !== undefined) {
			id = String(id == null ? "" : id).trim().toLowerCase();
			return !id || id === "0" || id === "00000000-0000-0000-0000-000000000000";
		}
		return !String(item && item.NguoiKiemTra || "").trim();
	}
	function wmWorkPeopleConflict(item) {
		function normalized(value) {
			var text = String(value == null ? "" : value).trim().toLowerCase();
			return text === "0" || text === "00000000-0000-0000-0000-000000000000" ? "" : text;
		}
		function samePerson(idKey, nameKey) {
			var executor = normalized(item.NguoiThucHienId), other = normalized(item[idKey]);
			if (item.NguoiThucHienId !== undefined && item[idKey] !== undefined) return !!executor && !!other && executor === other;
			var executorName = normalized(item.NguoiThucHien), otherName = normalized(item[nameKey]);
			return !!executorName && !!otherName && executorName === otherName;
		}
		var warnings = [];
		if (samePerson("NguoiKiemTraId", "NguoiKiemTra")) warnings.push("Người kiểm tra trùng Người thực hiện");
		if (samePerson("AssignTo", "AssignName")) warnings.push("AssignTo trùng Người thực hiện");
		return warnings.join("; ");
	}
	function wmWorkMissingAssignTo(item) {
		var id = item && item.AssignTo;
		if (id !== undefined) {
			id = String(id == null ? "" : id).trim().toLowerCase();
			return !id || id === "0" || id === "00000000-0000-0000-0000-000000000000";
		}
		return !String(item && item.AssignName || "").trim();
	}
	function wmMarkEmptyPeopleCells(grid) {
		/* Xác định cột theo data-field của tiêu đề (đúng cả khi cột bị kéo đổi vị trí) */
		var reviewerIndex = grid.thead.find("th[data-field='NguoiKiemTra']").index();
		var assignIndex = grid.thead.find("th[data-field='AssignName']").index();
		grid.tbody.children("tr[data-uid]").each(function () {
			var item = grid.dataItem(this), $cells = $(this).children("td");
			if (!item) return;
			if (reviewerIndex >= 0) $cells.eq(reviewerIndex).toggleClass("table-warning", wmWorkMissingReviewer(item));
			if (assignIndex >= 0) $cells.eq(assignIndex).toggleClass("table-warning", wmWorkMissingAssignTo(item));
		});
	}
	function onGridDataBound_Combined(e) {
		window.__wmLuoiDaDoc = true;   // cây thống kê dùng lại dữ liệu lưới khi đủ điều kiện (xem thuDungLuoi)
		if (typeof wmTheoDoiLuoi === "function") wmTheoDoiLuoi(e.sender.dataSource);
		// Huy hiệu Checklist · Nhãn cạnh tên việc (01/12/2026): 1 lượt SBCV.tomTat cho các việc đang hiện — sb-qlcv-huyhieu.js
		(function (grid) { if (window.SBHH) SBHH.luoi(grid); else $.ajax({ url: "/js/sb-qlcv-huyhieu.js", dataType: "script", cache: true }).done(function () { if (window.SBHH) SBHH.luoi(grid); }); })(e.sender);
		wmMarkEmptyPeopleCells(e.sender);
		syncSidebarPerson();
		endGridLoading();
		onGridDataBoundHideHeader(e);
		// Công việc con mặc định thu gọn; Kendo mở chi tiết khi người dùng bấm mũi tên.
		if(window.__workViewMode==="gantt")renderWorkGantt(gridRowsForGantt(e.sender));
		var total = Number(e.sender.dataSource.total() || 0);
		if (window.__currentStatusTab === "all") {
			if (!window.__locNhanh) $("#allWorkCount").text(total);   // 01/12/2026: đang lọc nhanh thì số trên tab giữ tổng của tab (số lọc nhanh hiện ở ô lọc)
			window.__allGridRowsSnapshot = $.map(e.sender.dataSource.data() || [], function (item) {
				return item && typeof item.toJSON === "function" ? item.toJSON() : item;
			});
			window.__gridInitialDataReady = true;
			selectDefaultStatusTabWithData();
		}
		renderWorkloadPeopleFromGrid(e.sender);
		renderPendingPeopleFromGrid(e.sender);
		if (typeof window.renderWorkWarningsFromGrid === "function") {
			window.renderWorkWarningsFromGrid(e.sender);
		}
		/* Dashboard cột phải lấy dữ liệu toàn bộ theo khoảng ngày, không lấy theo trang grid. */
		schedulePhanViecDashboard(80);
		scheduleThongKeXuLyCongViec(80);
		/* Cây Dự án / Người thực hiện: tự tải lại khi bộ lọc đổi, chỉ vẽ lại khi chọn nút cây. */
		if (typeof window.scheduleWorkTree === "function") window.scheduleWorkTree(120);
		/* Kendo cập nhật pager/content sau DataBound; đồng bộ lại toàn bộ cột trái. */
		window.requestAnimationFrame(function () {
			window.requestAnimationFrame(syncPersonInsightHeight);
		});
		if (typeof onGridDataBound === "function") {
			onGridDataBound(e);
		}
		if (window.WorkHistory) {
			WorkHistory.restoreGrid(e.sender);
		}
	}
	function onDetailGridDataBound(e) {
		e.sender.thead.hide();
		if (e.sender.dataSource.view().length === 0) {
			e.sender.wrapper.closest("tr.k-detail-row").hide();
		}
	}
	function openPersonInsight(id, name) {
		window.__statNguoiThucHienId = String(id || "");
		window.__statNguoiThucHienName = name || "Nhân sự";
		syncSidebarPerson();
		if ($("#wmRefinedView").is("[data-insight-collapsed]")) {
			setPersonInsightVisibility(false, true);
		}
		$("#wmPersonInsightName").text("Bảng điều hành");
		$("#wmPersonInsightMode").text("Grid đang lọc theo: " + window.__statNguoiThucHienName);
		$("#wmPersonInsight").attr("aria-hidden", $("#wmRefinedView").is("[data-insight-collapsed]") ? "true" : "false");
		syncPersonInsightHeight();
	}
	function syncPersonInsightHeight() {
		var $panel = $("#wmPersonInsight");
		if ($panel.closest("#wmRefinedView").length) { $panel.css("height", ""); return; }
		var $gridColumn = $("#wmTasksSection").first();
		if (!$panel.length || !$gridColumn.length) {
			return;
		}
		if (window.matchMedia("(max-width: 1199.98px)").matches) {
			$panel.css("height", "");
			return;
		}
		/* Đo nội dung thật để không bị vòng lặp do CSS Grid kéo giãn hai cột. */
		var viewbarHeight = $("#wmTasksSection > .card-header").first().outerHeight(true) || 0;
		var gridAreaHeight = $("#wmGridArea").first().outerHeight(true) || 0;
		var borderHeight = ($gridColumn.outerHeight() - $gridColumn.innerHeight()) || 0;
		var gridHeight = Math.ceil(viewbarHeight + gridAreaHeight + borderHeight);
		if (gridHeight > 0) {
			$panel.css("height", gridHeight + "px");
		}
	}
	function bindPersonInsightHeight() {
		var gridColumn = $("#wmTasksSection").first().get(0);
		var gridArea = $("#wmGridArea").first().get(0);
		var viewbar = $("#wmTasksSection > .card-header").first().get(0);
		if (!gridColumn || !gridArea) {
			return;
		}
		if (window.__personInsightResizeObserver) {
			window.__personInsightResizeObserver.disconnect();
		}
		if (window.ResizeObserver) {
			window.__personInsightResizeObserver = new ResizeObserver(function () {
				syncPersonInsightHeight();
			});
			window.__personInsightResizeObserver.observe(gridColumn);
			window.__personInsightResizeObserver.observe(gridArea);
			if (viewbar) window.__personInsightResizeObserver.observe(viewbar);
		}
		$(window).off("resize.wmPersonInsight").on("resize.wmPersonInsight", function () {
			syncPersonInsightHeight();
		});
		syncPersonInsightHeight();
	}
	function closePersonInsight() {
		window.__statNguoiThucHienId = null;
		window.__statNguoiThucHienName = "";
		window.__pendingPeopleSnapshot = [];
		window.__workloadPeopleSnapshot = [];
		var personDropDown = $("#FilterNguoiThucHienId").data("kendoDropDownList");
		var statusDropDown = $("#FilterTrangThaiId").data("kendoDropDownList");
		if (personDropDown) {
			personDropDown.value("");
		}
		if (statusDropDown) {
			statusDropDown.value("");
		}
		$("#pendingPeopleList .btn, #workloadPeopleList .btn").removeClass("active");
		applyStatusTab("all", {reloadGrid: false, persist: true});
		$("#wmPersonInsightName").text("Bảng điều hành");
		$("#wmPersonInsightMode").text("Toàn bộ dữ liệu theo khoảng thời gian");
		$("#wmPersonInsight").attr("aria-hidden", $("#wmRefinedView").is("[data-insight-collapsed]") ? "true" : "false");
		refreshGrid(0);
	}
	function getWorkNumber(item, names) {
		for (var i = 0; i < names.length; i++) {
			var value = item[names[i]];
			if (value !== null && value !== undefined && value !== "") {
				return Number(value) || 0;
			}
		}
		return 0;
	}
	function isWorkOverdue(item) {
		if (Number(item.TrangThaiId) === 6) {
			return false;
		}
		var value = item.DuKienDenNgay || item.DenNgay || item.NgayKetThuc;
		if (!value) {
			return false;
		}
		var date = value instanceof Date ? value : kendo.parseDate(value);
		return date && date.getTime() < new Date().setHours(0, 0, 0, 0);
	}
	function getWorkDate(item, names) {
		for (var i = 0; i < names.length; i++) {
			if (!item[names[i]]) {
				continue;
			}
			var value = item[names[i]] instanceof Date ? item[names[i]] : kendo.parseDate(item[names[i]]);
			if (value) {
				return value;
			}
		}
		return null;
	}
	function formatInsightDate(value) {
		return value ? kendo.toString(value, "dd/MM/yyyy") : "Chưa có dữ liệu";
	}
	function renderPersonInsight(grid) {
		if (!grid) {
			return;
		}
		var rows = grid.dataSource.view() || [];
		var total = rows.length;
		var done = 0;
		var pending = 0;
		var error = 0;
		var active = 0;
		var overdue = 0;
		var actualHours = 0;
		var expectedHours = 0;
		var projects = {};
		var people = {};
		var earliestDate = null;
		var latestDate = null;
		var earliestWork = "";
		var latestWork = "";
		for (var i = 0; i < rows.length; i++) {
			var item = rows[i];
			var status = Number(item.TrangThaiId || 0);
			if (status === 6) {
				done++;
			} else if (!item.IsXacNhan || status === 5) {
				pending++;
			} else if (status === 7 || status === 8) {
				error++;
			} else {
				active++;
			}
			if (isWorkOverdue(item)) {
				overdue++;
			}
			actualHours += getWorkNumber(item, ["TongThoiGianThucHien", "SoGioCong", "GioCongThucTe"]);
			expectedHours += getWorkNumber(item, ["GioCongDuKien", "TongGioCongDuKien"]);
			var personName = $.trim(item.UserName || item.NguoiThucHienUser || item.NguoiThucHien || "") || "Chưa xác định";
			people[personName] = (people[personName] || 0) + 1;
			var projectName = $.trim(item.DuAn || "") || "Chưa xác định dự án";
			if (!projects[projectName]) {
				projects[projectName] = {count: 0, done: 0, overdue: 0, actualHours: 0, expectedHours: 0, people: {}};
			}
			projects[projectName].count++;
			if (status === 6) {
				projects[projectName].done++;
			}
			if (isWorkOverdue(item)) {
				projects[projectName].overdue++;
			}
			projects[projectName].actualHours += getWorkNumber(item, ["TongThoiGianThucHien", "SoGioCong", "GioCongThucTe"]);
			projects[projectName].expectedHours += getWorkNumber(item, ["GioCongDuKien", "TongGioCongDuKien"]);
			projects[projectName].people[personName] = true;
			var startDate = getWorkDate(item, ["DuKienTuNgay", "TuNgay", "NgayBatDau", "CreatedDate"]);
			var endDate = getWorkDate(item, ["DuKienDenNgay", "DenNgay", "NgayKetThuc", "NgayHoanThanh"]);
			if (startDate && (!earliestDate || startDate < earliestDate)) {
				earliestDate = startDate;
				earliestWork = item.TenCongViec || "Công việc bắt đầu sớm nhất";
			}
			if (endDate && (!latestDate || endDate > latestDate)) {
				latestDate = endDate;
				latestWork = item.TenCongViec || "Công việc kết thúc trễ nhất";
			}
		}
		var completion = total ? Math.round(done * 100 / total) : 0;
		$("#wmPersonInsightName").text(window.__statNguoiThucHienName || "Tổng quan điều hành");
		$("#wmPersonInsightMode").text(window.__statNguoiThucHienId ? "Phân tích công việc của cá nhân được chọn" : "Tổng hợp dữ liệu công việc đang hiển thị");
		$("#wmPersonTotal").text(total);
		$("#wmPersonCompleted").text(done);
		$("#wmPersonOverdue").text(overdue);
		$("#wmPersonProgress").text(completion + "%");
		$("#wmPersonActualHours").text(kendo.toString(actualHours, "n1"));
		$("#wmPersonExpectedHours").text(kendo.toString(expectedHours, "n1"));
		$("#wmPersonPeopleCount").text(Object.keys(people).length);
		var doneEnd = total ? done * 100 / total : 0;
		var activeEnd = doneEnd + (total ? active * 100 / total : 0);
		var pendingEnd = activeEnd + (total ? pending * 100 / total : 0);
		$("#wmPersonStatusChart").attr("data-progress", completion + "%").css({"--app-ui-done": doneEnd + "%", "--app-ui-active": activeEnd + "%", "--app-ui-pending": pendingEnd + "%"});
		$("#wmPersonDoneLegend").text(done);
		$("#wmPersonActiveLegend").text(active);
		$("#wmPersonPendingLegend").text(pending);
		$("#wmPersonErrorLegend").text(error);
		var projectItems = Object.keys(projects).map(function (name) {
			return {name: name, count: projects[name].count, done: projects[name].done, overdue: projects[name].overdue, actualHours: projects[name].actualHours, expectedHours: projects[name].expectedHours, peopleCount: Object.keys(projects[name].people).length};
		}).sort(function (a, b) {
			return b.count - a.count;
		});
		var $projects = $("#wmPersonProjects").empty();
		if (!projectItems.length) {
			$projects.html('<span class="text-muted small">Chưa có dữ liệu dự án.</span>');
		} else {
			var $comparison = $('<div class="list-group list-group-flush">');
			projectItems.forEach(function (project, index) {
				var workPercent = total ? Math.round(project.count * 100 / total) : 0;
				var completionPercent = project.count ? Math.round(project.done * 100 / project.count) : 0;
				var effortPercent = project.expectedHours > 0 ? Math.round(project.actualHours * 100 / project.expectedHours) : 0;
				var effortWidth = Math.min(100, effortPercent);
				var effortState = effortPercent > 110 ? "bg-danger" : effortPercent > 90 ? "bg-warning" : "bg-success";
				var $row = $('<div class="list-group-item px-0 d-flex flex-wrap align-items-center">');
				var $label = $('<div class="d-flex flex-column pr-3" style="flex:0 0 40%;min-width:0">').append($('<strong class="text-truncate">').attr("title", project.name).text((index + 1) + ". " + project.name)).append($('<small class="text-muted">').html(project.count + ' việc · ' + project.done + ' hoàn thành' + (project.overdue ? ' · <b class="text-danger">' + project.overdue + ' quá hạn</b>' : '')));
				var $plot = $('<div class="flex-grow-1">');
				var series = function (name, width, cls, text) { return $('<div class="d-flex align-items-center small mb-1">').append($('<span class="text-muted font-weight-bold mr-2" style="width:24px">').text(name)).append($('<div class="progress progress-xs flex-grow-1 mb-0">').append($('<div class="progress-bar ' + cls + '">').css("width", width + "%"))).append($('<strong class="ml-2 text-right" style="width:42px">').text(text)); };
				$plot.append(series("KL", workPercent, "bg-primary", workPercent + "%"));
				$plot.append(series("HT", completionPercent, "bg-info", completionPercent + "%"));
				$plot.append(series("GC", effortWidth, effortState, project.expectedHours > 0 ? effortPercent + "%" : "—"));
				$row.append($label).append($plot);
				$comparison.append($row);
			});
			$projects.append($comparison);
		}
		$("#wmPersonEarliestDate").text(formatInsightDate(earliestDate));
		$("#wmPersonEarliestWork").text(earliestWork || "Chưa xác định công việc");
		$("#wmPersonLatestDate").text(formatInsightDate(latestDate));
		$("#wmPersonLatestWork").text(latestWork || "Chưa xác định công việc");
		$("#wmPersonDuration").text(earliestDate && latestDate ? Math.max(0, Math.ceil((latestDate - earliestDate) / 86400000)) + " ngày" : "Chưa đủ dữ liệu");
		$("#wmPersonInsight").attr("aria-hidden", $("#wmRefinedView").is("[data-insight-collapsed]") ? "true" : "false");
		syncPersonInsightHeight();
		setTimeout(function () {
			grid.resize(true);
		}, 50);
	}
	// Thẻ người (dùng chung cho "Ai đang chờ xác nhận?" và "Khối lượng theo người"): avatar chữ cái, tên, thanh tỉ lệ, số việc
	function personInitials(name){var w=$.trim(name||"").split(/\s+/).filter(Boolean);if(!w.length)return "?";if(w.length===1)return w[0].substr(0,2).toUpperCase();return (w[0].charAt(0)+w[w.length-1].charAt(0)).toUpperCase()}
	function personTile(item,max,tone,title,onClick,wrap){
		var pct=max?Math.max(6,Math.round(item.count*100/max)):0;
		var $btn=$("<button>",{type:"button",class:"btn btn-light btn-block d-flex align-items-center text-left px-2 py-1 border-0 rounded-0",title:title,"data-user-id":item.id})
			.append($("<span>",{class:"img-size-32 rounded-circle bg-white border text-"+tone+" font-weight-bold small d-inline-flex align-items-center justify-content-center flex-shrink-0 mr-2"}).text(personInitials(item.name)))
			.append($("<span>",{class:"d-block flex-grow-1 text-left mr-2"}).css("min-width",0)
				.append($("<span>",{class:"d-block font-weight-bold text-body text-break"+(wrap?" text-wrap":""),title:item.name}).text(item.name))
				.append($("<span>",{class:"progress progress-xxs mt-1 mb-0"}).append($("<span>",{class:"progress-bar bg-"+tone}).css("width",pct+"%"))))
			.append($("<span>",{class:"badge badge-pill badge-"+tone+" flex-shrink-0"}).text(item.count));
		if(window.__statNguoiThucHienId&&String(window.__statNguoiThucHienId)===String(item.id))$btn.addClass("active");
		$btn.on("click",onClick);
		// Khi wrap: chiều rộng theo nội dung thực, tự xuống hàng theo chiều rộng card
		// (không phụ thuộc breakpoint màn hình); dùng chung Bootstrap grid/flex.
		if(wrap) return $("<div>",{class:"col-auto flex-grow-1 mw-100 px-1 mb-1 d-flex"}).append($btn.addClass("w-100 align-self-stretch"));
		return $("<div>",{class:"col-12 px-1 border-bottom"}).append($btn);
	}
	function drawPendingPeople(arr){var $list=$("#pendingPeopleList");arr=arr||[];if(!arr.length){$list.html('<span class="col text-muted small pb-2">Chưa có người chờ duyệt trong trang dữ liệu hiện tại.</span>');return}$list.empty();var max=arr.reduce(function(m,x){return Math.max(m,x.count)},0);arr.forEach(function(item){$list.append(personTile(item,max,"warning","Lọc công việc chờ duyệt của "+item.name,function(){filterByPendingPerson(item.id,item.name)}))})}
	function renderPendingPeopleFromGrid(grid){if(window.__statNguoiThucHienId){drawPendingPeople(window.__pendingPeopleSnapshot);return}var rows=grid.dataSource.view()||[],map={};for(var i=0;i<rows.length;i++){var x=rows[i];if(x.IsLanhDao&&!x.IsXacNhan&&x.NguoiThucHienId){var id=String(x.NguoiThucHienId),name=$.trim(x.NguoiThucHien||x.NguoiThucHienUser||"")||"Chưa xác định";if(!map[id])map[id]={id:id,name:name,count:0};map[id].count++}}window.__pendingPeopleSnapshot=Object.keys(map).map(function(id){return map[id]}).sort(function(a,b){return b.count-a.count}).slice(0,6);drawPendingPeople(window.__pendingPeopleSnapshot)}
	function updateWorkloadSummary(arr) {
		arr = arr || [];
		var totalPeople = arr.length;
		var totalWork = 0;
		for (var i = 0; i < arr.length; i++) {
			totalWork += Number(arr[i].count || 0);
		}
		$("#workloadPeopleCount").text(totalPeople);
		$("#workloadWorkCount").text(totalWork);
	}
	function drawWorkloadPeople(arr) {
		var $list = $("#workloadPeopleList");
		arr = arr || [];
		updateWorkloadSummary(arr);
		if (!arr.length) {
			$list.html('<span class="col text-muted small pb-2">Chưa có dữ liệu công việc trong trang hiện tại.</span>');
			return;
		}
		$list.empty();
		var max = arr.reduce(function (m, x) { return Math.max(m, x.count); }, 0);
		arr.forEach(function (item) {
			$list.append(personTile(item, max, "info", "Lọc toàn bộ công việc của " + item.name, function () {
				filterByWorkloadPerson(item.id, item.name);
			}, true));
		});
	}
	function renderWorkloadPeopleFromGrid(grid) {
		if (window.__statNguoiThucHienId && window.__workloadPeopleSnapshot.length) {
			drawWorkloadPeople(window.__workloadPeopleSnapshot);
			return;
		}
		var rows = grid.dataSource.view() || [];
		var map = {};
		for (var i = 0; i < rows.length; i++) {
			var x = rows[i];
			if (!x.NguoiThucHienId) {
				continue;
			}
			var id = String(x.NguoiThucHienId);
			var name = $.trim(x.UserName || x.NguoiThucHienUser || x.NguoiThucHien || "") || "Chưa xác định";
			if (!map[id]) {
				map[id] = {
					id: id,
					name: name,
					count: 0
				};
			}
			map[id].count++;
		}
		window.__workloadPeopleSnapshot = Object.keys(map)
			.map(function (id) {
				return map[id];
			})
			.sort(function (a, b) {
				return b.count - a.count;
			});
		drawWorkloadPeople(window.__workloadPeopleSnapshot);
	}
	function filterByWorkloadPerson(id, name) {
		if (!id) {
			return;
		}
		wmClearIncomingSelection();
		window.__statNguoiThucHienId = String(id);
		window.__statNguoiThucHienName = name || "";
		openPersonInsight(id, name);
		var ddl = $("#FilterNguoiThucHienId").data("kendoDropDownList");
		if (ddl) {
			try {
				ddl.value(String(id));
			} catch (e) {
			}
		}
		$("#workloadPeopleList .btn")
			.removeClass("active")
			.filter('[data-user-id="' + String(id) + '"]')
			.addClass("active");
		$("#pendingPeopleList .btn").removeClass("active");
		refreshGrid(0);
	}
	function refreshAllWorkloadPeople() {
		window.__statNguoiThucHienId = null;
		window.__statNguoiThucHienName = "";
		window.__workloadPeopleSnapshot = [];
		var ddl = $("#FilterNguoiThucHienId").data("kendoDropDownList");
		if (ddl) {
			ddl.value("");
		}
		$("#workloadPeopleCount").text("0");
		$("#workloadWorkCount").text("0");
		$("#workloadPeopleList").html('<span class="col text-muted small pb-2">Đang tổng hợp lại...</span>');
		refreshGrid(0);
	}
	function filterByPendingPerson(id,name){if(!id)return;window.__statNguoiThucHienId=String(id);window.__statNguoiThucHienName=name||"";openPersonInsight(id,name);$("#TextSearch").val("");applyStatusTab("choduyet",{reloadGrid:false,persist:true});var ddl=$("#FilterNguoiThucHienId").data("kendoDropDownList");if(ddl){try{ddl.value(String(id))}catch(e){}}$("#pendingPeopleList .btn").removeClass("active").filter('[data-user-id="'+String(id)+'"]').addClass("active");refreshGrid(0)}
	function clearPendingPersonFilter(reload){window.__statNguoiThucHienId=null;window.__statNguoiThucHienName="";var ddl=$("#FilterNguoiThucHienId").data("kendoDropDownList");if(ddl)ddl.value("");$("#pendingPeopleList .btn").removeClass("active");if(reload!==false)refreshGrid(0)}
	function refreshAllPendingFromPeopleTitle(){window.__statNguoiThucHienId=null;window.__statNguoiThucHienName="";window.__pendingPeopleSnapshot=[];window.__workloadPeopleSnapshot=[];var ddl=$("#FilterNguoiThucHienId").data("kendoDropDownList");if(ddl)ddl.value("");$("#TextSearch").val("");applyStatusTab("choduyet",{reloadGrid:false,persist:true});$("#pendingPeopleList").html('<span class="col text-muted small pb-2">Đang thống kê lại toàn bộ chờ xác nhận...</span>');refreshGrid(0);scheduleThongKeXuLyCongViec(100,true)}
	function readDropDown(id){var ddl=$("#"+id).data("kendoDropDownList");if(ddl)ddl.dataSource.read()}
	function ensureQuickFilterLoaded(){if(window.__quickFilterLoaded)return;window.__quickFilterLoaded=true;readDropDown("PhongBanId");readDropDown("FilterNguoiThucHienId")}
	function ensureAdvancedFilterLoaded(){if(window.__advancedFilterLoaded)return;window.__advancedFilterLoaded=true;readDropDown("FilterTrangThaiId");readDropDown("FilterDuAnId");readDropDown("FilterGiaiDoanId");readDropDown("FilterNguoiKiemTraId");readDropDown("FilterAssignToId")}
	var __ddlNguoiSetOnce=false;
	function onPhongBanDataBoundNew(e) {
		if (!e.sender.value()) {
			e.sender.value("");
		}
	}
	function onNguoiThucHienDataBound(e){if(__ddlNguoiSetOnce)return;__ddlNguoiSetOnce=true}
	function refreshStatisticIfNeeded(delay) {
		scheduleThongKeXuLyCongViec(delay);
	}
function onPhongBanChange() {
		window.__pendingPeopleSnapshot = [];
		window.__workloadPeopleSnapshot = [];
		var nguoi = $("#FilterNguoiThucHienId").data("kendoDropDownList");
		var tt = $("#FilterTrangThaiId").data("kendoDropDownList");
		if (nguoi) {
			__ddlNguoiSetOnce = false;
			nguoi.value("");
			nguoi.dataSource.read();
		}
		if (tt && window.__advancedFilterLoaded) {
			tt.value("");
			tt.dataSource.read();
		}
		refreshGrid(150);
		refreshStatisticIfNeeded(190);
	}
	function formatWorkFilterDate(date) {
		if (!date) {
			return "--/--/----";
		}
		return kendo.toString(date, "dd/MM/yyyy");
	}
	function updateTopbarDateRange() {
		var from = getDatePickerValue("FilterTuNgay");
		var to = getDatePickerValue("FilterDenNgay");
		$("#wmTopbarFromDate").text(formatWorkFilterDate(from));
		$("#wmTopbarToDate").text(formatWorkFilterDate(to));
		if (!from && !to) {
			$("#wmTopbarFromDate").text("Tất cả");
			$("#wmTopbarToDate").text("thời gian");
			$("#wmDateRangeInfo").attr("title", "Không giới hạn ngày làm việc");
			return;
		}
		$("#wmDateRangeInfo").attr("title", "Khoảng lọc: " + formatWorkFilterDate(from) + " - " + formatWorkFilterDate(to) + ". Mũi tên trái giảm Từ ngày 1 tháng; mũi tên phải tăng Đến ngày 1 tháng.");
	}
	function addMonthsSafe(date, months) {
		if (!date) {
			return null;
		}
		var source = new Date(date.getTime());
		var day = source.getDate();
		var target = new Date(source.getFullYear(), source.getMonth() + months, 1);
		var lastDay = new Date(target.getFullYear(), target.getMonth() + 1, 0).getDate();
		target.setDate(Math.min(day, lastDay));
		target.setHours(source.getHours(), source.getMinutes(), source.getSeconds(), source.getMilliseconds());
		return target;
	}
	function shiftWorkDateRange(monthOffset) {
		monthOffset = Number(monthOffset) || 0;
		if (!monthOffset) {
			return;
		}
		var fromPicker = $("#FilterTuNgay").data("kendoDatePicker");
		var toPicker = $("#FilterDenNgay").data("kendoDatePicker");
		if (!fromPicker || !toPicker) {
			ensureQuickFilterLoaded();
			setTimeout(function () {
				shiftWorkDateRange(monthOffset);
			}, 100);
			return;
		}
		var currentFrom = fromPicker.value();
		var currentTo = toPicker.value();
		var now = new Date();
		if (!currentFrom) {
			currentFrom = new Date(now.getFullYear(), now.getMonth(), 1);
			fromPicker.value(currentFrom);
		}
		if (!currentTo) {
			currentTo = now;
			toPicker.value(currentTo);
		}
		if (monthOffset < 0) {
			var newFrom = addMonthsSafe(currentFrom, -1);
			fromPicker.value(newFrom);
		}
		if (monthOffset > 0) {
			var newTo = addMonthsSafe(currentTo, 1);
			toPicker.value(newTo);
		}
		updateTopbarDateRange();
		window.__pendingPeopleSnapshot = [];
		window.__workloadPeopleSnapshot = [];
		if (window.__quickFilterLoaded) {
			readDropDown("PhongBanId");
			readDropDown("FilterNguoiThucHienId");
		}
		if (window.__advancedFilterLoaded) {
			readDropDown("FilterTrangThaiId");
		}
		refreshGrid(0);
		refreshStatisticIfNeeded(80);
		schedulePhanViecDashboard(100);
	}
	function onDateRangeChange() {
		window.__pendingPeopleSnapshot = [];
		window.__workloadPeopleSnapshot = [];
		updateTopbarDateRange();
		if (window.__quickFilterLoaded) {
			readDropDown("PhongBanId");
			readDropDown("FilterNguoiThucHienId");
		}
		if (window.__advancedFilterLoaded) {
			readDropDown("FilterTrangThaiId");
		}
		refreshGrid(150);
		refreshStatisticIfNeeded(190);
		schedulePhanViecDashboard(100);
	}
	function onSimpleFilterChange(){window.__pendingPeopleSnapshot=[];window.__workloadPeopleSnapshot=[];refreshGrid(140);refreshStatisticIfNeeded(180)}
	function onNguoiThucHienRangeChange(){window.__pendingPeopleSnapshot=[];window.__workloadPeopleSnapshot=[];window.__statNguoiThucHienId=null;window.__statNguoiThucHienName="";$("#pendingPeopleList .btn").removeClass("active");var tt=$("#FilterTrangThaiId").data("kendoDropDownList");if(tt&&window.__advancedFilterLoaded){tt.value("");tt.dataSource.read()}refreshGrid(140);refreshStatisticIfNeeded(180)}
	var dsWeight=[{Text:"0.5 (Rất nhỏ)",Value:.5},{Text:"1 (Bình thường)",Value:1},{Text:"2 (Cao)",Value:2},{Text:"3 (Rất cao)",Value:3},{Text:"5 (Siêu cao)",Value:5}],dsPriority=[{Text:"1 - Thấp",Value:1},{Text:"2 - Trung bình",Value:2},{Text:"3 - Cao",Value:3},{Text:"4 - Khẩn",Value:4},{Text:"5 - Rất khẩn",Value:5}],dsReturnCount=Array.from({length:11},function(_,i){return{Text:i+" lần",Value:i}}),dsBlockedFlag=[{Text:"Bình thường",Value:false},{Text:"Bị dừng",Value:true}];
	function getTextByValue(ds,value){if(value===null||value===undefined)return"";for(var i=0;i<ds.length;i++)if(String(ds[i].Value)===String(value))return ds[i].Text;return""}
	function ExportExcel(){$.ajax({type:"POST",url:'/ThongKeBaoCaoCongViec/ExportExcel',data:gridDataFilter(),success:function(data){if(data&&data.Status){window.location.href=data.Data.Host+data.Data.DocumentUrl;return}showErrorNotify(data?data.Message:"Export lỗi")},error:function(_,__,error){showErrorNotify(error)}})}
	function updatePendingStatisticCount(count) {
		count = Number(count);
		if (isNaN(count)) {
			count = 0;
		}
		$("#pendingApprovalCount").text(count)
			.toggleClass("badge-warning", count > 0).toggleClass("badge-light", count <= 0)
			.attr("data-attention", count > 0 ? "" : null);
		$("#pendingApprovalIcon").toggleClass("text-warning", count > 0).attr("data-attention", count > 0 ? "" : null);
	}
	function updateMyTaskStatisticCount(count) {
		count = Number(count);
		$("#myWorkCount").text(isNaN(count) ? 0 : count);
	}
	function scheduleThongKeXuLyCongViec(delay, force) {
		clearTimeout(window.__statisticTimer);
		window.__statisticTimer = setTimeout(function () {
			ThongKeXuLyCongViec(force === true);
		}, typeof delay === "number" ? delay : 180);
	}
	// API hiện có phân trang: tải lần lượt tất cả trang rồi lọc trước khi phân trang tại view.
	function wmIsAssignedOpenWork(item) {
		var me = String(window.__myId || "").trim().toLowerCase();
		var assignee = item.AssignTo != null ? item.AssignTo : item.assignTo;
		var status = item.TrangThaiId != null ? item.TrangThaiId : item.trangThaiId;
		return !!me && String(assignee || "").trim().toLowerCase() === me &&
			status != null && String(status).trim() !== "" && Number.isFinite(Number(status)) && Number(status) !== 6;
	}
	function wmLoadAssignedRows(params) {
		var incomingKey = params && params.wmIncomingPersonId;
		var deferred = $.Deferred(), xhr = null, cancelled = false;
		var rows = [], seen = Object.create(null), page = 1, pageSize = 500; // trang lớn: ít lượt gọi hơn (trước 100/lượt)
		var promise = deferred.promise();
		promise.abort = function () {
			cancelled = true;
			if (xhr) xhr.abort();
			deferred.reject(null, "abort");
		};
		function readPage() {
			if (cancelled) return;
			var data = $.extend({}, params, {
				AssignTo: window.__myId, TrangThaiId: 0, NguoiThucHienId: null,
				NguoiKiemTraId: null, IsLanhDao: null, IsXacNhan: null,
				page: page, pageSize: pageSize, skip: (page - 1) * pageSize, take: pageSize
			});
			delete data.wmIncomingPersonId;
			xhr = $.ajax({
				url: '/QuanLyCongViec/GetListPhanViec',
				type: "GET", data: data, cache: false
			}).done(function (response) {
				if (cancelled) return;
				if (!response || response.Errors || response.errors || response.Status === false) {
					deferred.reject(null, "error"); return;
				}
				var batch = response.Data || response.data;
				if (!Array.isArray(batch)) { deferred.reject(null, "error"); return; }
				var added = 0;
				$.each(batch, function (_, item) {
					var key = String(item.Id || item.id || "").toLowerCase();
					if (key && seen[key]) return;
					if (key) seen[key] = true;
					rows.push(item); added++;
				});
				var total = getTotalFromGridResponse(response);
				if (rows.length < total) {
					if (!batch.length || !added) { deferred.reject(null, "error"); return; }
					page++; readPage(); return;
				}
				deferred.resolve($.grep(rows, function(item){return wmIsAssignedOpenWork(item)&&wmMatchesIncomingPerson(item,incomingKey);}));
			}).fail(function (request, status) { deferred.reject(request, status); });
		}
		if (!String(window.__myId || "").trim()) deferred.resolve([]);
		else readPage();
		return promise;
	}
	/* Tải toàn bộ các trang theo bộ lọc rồi lọc ở máy (tab Theo dõi: đã xác nhận và chưa hoàn thành).
	   API lọc được IsXacNhan nhưng không lọc được "khác trạng thái 6" nên phải lọc sau khi tải.
	   Trước đây lưới chỉ lọc trên 1 trang đầu → danh sách thiếu, lệch với số trên tab. */
	function wmLoadProcessingRows(params) {
		var deferred = $.Deferred(), xhr = null, cancelled = false;
		var rows = [], seen = Object.create(null), page = 1, pageSize = 500, maxRows = 5000; // trước 200/lượt
		var promise = deferred.promise();
		promise.abort = function () { cancelled = true; if (xhr) xhr.abort(); deferred.reject(null, "abort"); };
		function readPage() {
			if (cancelled) return;
			var data = $.extend({}, params, { IsXacNhan: true, page: page, pageSize: pageSize, skip: (page - 1) * pageSize, take: pageSize });
			xhr = $.ajax({ url: '/QuanLyCongViec/GetListPhanViec', type: "GET", data: data, cache: false })
				.done(function (response) {
					if (cancelled) return;
					var batch = response && (response.Data || response.data);
					if (!Array.isArray(batch)) { deferred.reject(null, "error"); return; }
					var added = 0;
					$.each(batch, function (_, item) {
						var key = String(item.Id || item.id || "").toLowerCase();
						if (key && seen[key]) return;
						if (key) seen[key] = true;
						rows.push(item); added++;
					});
					var total = getTotalFromGridResponse(response);
					if (rows.length < total && rows.length < maxRows && batch.length && added) { page++; readPage(); return; }
					deferred.resolve($.grep(rows, isConfirmedProcessingWork));
				}).fail(function (request, status) { deferred.reject(request, status); });
		}
		readPage();
		return promise;
	}
	function wmCanDeleteWork(item) {
		return !!item && window.__isXoa === true &&
			item.SoCongViecCon !== null && item.SoCongViecCon !== undefined &&
			String(item.SoCongViecCon).trim() !== "" && Number(item.SoCongViecCon) === 0 &&
			item.TrangThaiId !== null && item.TrangThaiId !== undefined &&
			String(item.TrangThaiId).trim() !== "" && Number(item.TrangThaiId) !== 6;
	}
	function wmCountParams(tab, extra) {
		return $.extend(wmTabFilter(tab), extra || {}, { Id: null, CongViecId: null, page: 1, pageSize: 1, skip: 0, take: 1 });
	}
	function getPendingCountParams() { return wmCountParams("choduyet"); }
	function getMyTaskCountParams() { return wmCountParams("mytasks"); }
	function getAssignedTaskCountParams() { return wmCountParams("assigned"); }
	function getAllCountParams() { return wmCountParams("all"); }
	function getStatusCountParams(statusId) { return wmCountParams("hoanthanh", { TrangThaiId: statusId }); }
	function getProcessingCountParams(statusId) { return wmCountParams("dangxuly", { TrangThaiId: statusId || 0 }); }
	function updateAllWorkCount(count) {
		count = Number(count);
		$("#allWorkCount").text(isNaN(count) ? 0 : count);
	}
	function updateProcessingWorkCount(count) {
		count = Number(count);
		$("#processingWorkCount").text(isNaN(count) ? 0 : Math.max(0, count));
	}
	function updateWaitingCompleteCount(count) {
		count = Number(count);
		$("#waitingCompleteCount").text(isNaN(count) ? 0 : count);
	}
	function updateCompletedWorkCount(count) {
		count = Number(count);
		$("#completedWorkCount").text(isNaN(count) ? 0 : count);
	}
	function getTotalFromGridResponse(response) {
		if (!response) {
			return 0;
		}
		if (response.Total !== undefined && response.Total !== null) {
			return Number(response.Total) || 0;
		}
		if (response.total !== undefined && response.total !== null) {
			return Number(response.total) || 0;
		}
		if (response.Data && response.Data.Total !== undefined && response.Data.Total !== null) {
			return Number(response.Data.Total) || 0;
		}
		if (response.data && response.data.Total !== undefined && response.data.Total !== null) {
			return Number(response.data.Total) || 0;
		}
		return 0;
	}
	function selectDefaultStatusTabWithData() {
		if (window.__defaultStatusTabSelected || !window.__statusStatisticsLoaded || (!window.__gridInitialDataReady && !window.__choTaiLuoi)) return;
		var choTai = window.__choTaiLuoi === true; window.__choTaiLuoi = false; clearTimeout(window.__choTaiLuoiHet);
		var selectedKey = "all";
		/* Duyệt theo thứ tự hiển thị; Tất cả luôn là lựa chọn cuối cùng. */
		$("#mainTabs button[data-status-key]").not('[data-status-key="all"],[data-status-key="chuaxacdinh"]').each(function () {
			var count = Number($(this).find(".badge").text()) || 0;
			if (count > 0) {
				selectedKey = $(this).attr("data-status-key");
				return false;
			}
		});
		window.__defaultStatusTabSelected = true;
		applyStatusTab(selectedKey, {
			reloadGrid: choTai || window.__currentStatusTab !== selectedKey,
			persist: false
		});
	}
	function getStatisticRequestSet() {
		var selectedStatus = Number(getKendoValue("FilterTrangThaiId", "kendoDropDownList")) || 0;
		return {
			all: getAllCountParams(),
			pending: getPendingCountParams(),
			mine: getMyTaskCountParams(),
			assigned: getAssignedTaskCountParams(),
			completed: getStatusCountParams(6),
			processingStatus: selectedStatus,
			processingAll: selectedStatus === 6 ? null : getProcessingCountParams(selectedStatus),
			processingCompleted: selectedStatus === 0 ? getProcessingCountParams(6) : null
		};
	}
	function invalidateWorkStatisticCache() {
		window.__statisticLastSignature = null;
		window.__statisticLastLoadedAt = 0;
	}
	window.invalidateWorkStatisticCache = invalidateWorkStatisticCache;
	/* Đếm 6 tab trong MỘT lần gọi (GetDemTabPhanViec → sp_DUAN_QUANLYCONGVIEC_PhanViec_DemTab, đã đối chiếu khớp từng con số với cách cũ).
	   Lỗi / chưa có API → tự quay về cách cũ đếm từng tab (ThongKeXuLyCongViec_TungTab). */
	window.__demTabGopLoi = false;
	function ThongKeXuLyCongViec(force) {
		if (pvDangAn()) { window.__pvHoanDem = true; return; }   // 13/12/2026: nội dung Công việc đang ẩn → để khi mở tab
		if (window.__demTabGopLoi) return ThongKeXuLyCongViec_TungTab(force);
		var requestSet = getStatisticRequestSet(), requestSignature = JSON.stringify(requestSet), now = Date.now();
		if (!force && window.__statisticInFlightSignature === requestSignature) return;
		if (!force && window.__statisticLastSignature === requestSignature && now - window.__statisticLastLoadedAt < window.__statisticCacheTtl) { selectDefaultStatusTabWithData(); return; }
		window.__statisticInFlightSignature = requestSignature;
		var statisticRequestId = ++window.__statusStatisticRequestId;
		var base = wmBaseFilter(); delete base.Id; delete base.CongViecId;
		if (window.__demTabXhr && window.__demTabXhr.readyState !== 4) window.__demTabXhr.abort();
		window.__demTabXhr = $.ajax({ url: '/QuanLyCongViec/GetDemTabPhanViec', type: "GET", data: base, cache: false })
			.done(function (r) {
				if (statisticRequestId !== window.__statusStatisticRequestId) return;
				var d = r && r.status && r.data;
				if (!d) { window.__statisticInFlightSignature = null; window.__demTabGopLoi = true; return ThongKeXuLyCongViec_TungTab(true); }
				updateAllWorkCount(d.TatCa); updatePendingStatisticCount(d.ChoDuyet); updateCompletedWorkCount(d.HoanThanh);
				updateMyTaskStatisticCount(d.CaNhan); updateProcessingWorkCount(d.TheoDoi);
				if (!window.__incomingPersonId) $("#assignedWorkCount").text(d.ViecDen);
				$("#unassignedWorkCount").text(Number(d.ChuaXacDinh) || 0);
				window.__statisticInFlightSignature = null; window.__statisticLastSignature = requestSignature; window.__statisticLastLoadedAt = Date.now();
				window.__statusStatisticsLoaded = true; selectDefaultStatusTabWithData();
			})
			.fail(function (_, status) {
				if (status === "abort" || statisticRequestId !== window.__statusStatisticRequestId) return;
				window.__statisticInFlightSignature = null; window.__demTabGopLoi = true; ThongKeXuLyCongViec_TungTab(true);
			});
	}
	function ThongKeXuLyCongViec_TungTab(force) {
		var requestSet = getStatisticRequestSet();
		var requestSignature = JSON.stringify(requestSet);
		var now = Date.now();
		if (!force && window.__statisticInFlightSignature === requestSignature) return;
		if (!force && window.__statisticLastSignature === requestSignature && now - window.__statisticLastLoadedAt < window.__statisticCacheTtl) {
			selectDefaultStatusTabWithData();
			return;
		}
		window.__statisticInFlightSignature = requestSignature;
		var statisticRequestId = ++window.__statusStatisticRequestId;
		var processingPending = (requestSet.processingAll ? 1 : 0) + (requestSet.processingCompleted ? 1 : 0);
		var remainingRequests = 5 + processingPending;
		var hasRequestError = false;
		function completeStatisticRequest() {
			remainingRequests--;
			if (remainingRequests === 0 && statisticRequestId === window.__statusStatisticRequestId) {
				window.__statisticInFlightSignature = null;
				if (!hasRequestError) {
					window.__statisticLastSignature = requestSignature;
					window.__statisticLastLoadedAt = Date.now();
				}
				window.__statusStatisticsLoaded = true;
				selectDefaultStatusTabWithData();
			}
		}
		if (window.__allStatisticXhr && window.__allStatisticXhr.readyState !== 4) window.__allStatisticXhr.abort();
		window.__allStatisticXhr = $.ajax({
			url: '/QuanLyCongViec/GetListPhanViec',
			type: "GET",
			data: requestSet.all,
			cache: false,
			success: function (response) {
				if (statisticRequestId === window.__statusStatisticRequestId) updateAllWorkCount(getTotalFromGridResponse(response));
				completeStatisticRequest();
			},
			error: function (_, status) {
				if (status !== "abort") hasRequestError = true;
				completeStatisticRequest();
			}
		});
		var params = requestSet.pending;
		if (window.__statisticXhr && window.__statisticXhr.readyState !== 4) {
			window.__statisticXhr.abort();
		}
		window.__statisticXhr = $.ajax({
			url: '/QuanLyCongViec/GetListPhanViec',
			type: "GET",
			data: params,
			cache: false,
			success: function (response) {
				var count = getTotalFromGridResponse(response);
				updatePendingStatisticCount(count);
				completeStatisticRequest();
			},
			error: function (_, status) {
				if (status !== "abort") { hasRequestError = true; updatePendingStatisticCount(0); }
				completeStatisticRequest();
			}
		});
		if (window.__myTaskStatisticXhr && window.__myTaskStatisticXhr.readyState !== 4) {
			window.__myTaskStatisticXhr.abort();
		}
		window.__myTaskStatisticXhr = $.ajax({
			url: '/QuanLyCongViec/GetListPhanViec',
			type: "GET",
			data: requestSet.mine,
			cache: false,
			success: function (response) {
				updateMyTaskStatisticCount(getTotalFromGridResponse(response));
				completeStatisticRequest();
			},
			error: function (_, status) {
				if (status !== "abort") { hasRequestError = true; updateMyTaskStatisticCount(0); }
				completeStatisticRequest();
			}
		});
		if (window.__assignedTaskStatisticXhr && window.__assignedTaskStatisticXhr.readyState !== 4) window.__assignedTaskStatisticXhr.abort();
		window.__assignedTaskStatisticXhr = wmLoadAssignedRows(requestSet.assigned)
			.done(function (rows) {
				if (statisticRequestId === window.__statusStatisticRequestId && !window.__incomingPersonId) $("#assignedWorkCount").text(rows.length);
				completeStatisticRequest();
			})
			.fail(function (_, status) {
				if (status !== "abort") { hasRequestError = true; if(!window.__incomingPersonId) $("#assignedWorkCount").text("—"); }
				completeStatisticRequest();
			});
		if (window.__completedStatisticXhr && window.__completedStatisticXhr.readyState !== 4) {
			window.__completedStatisticXhr.abort();
		}
		window.__completedStatisticXhr = $.ajax({
			url: '/QuanLyCongViec/GetListPhanViec',
			type: "GET",
			data: requestSet.completed,
			cache: false,
			success: function (response) {
				updateCompletedWorkCount(getTotalFromGridResponse(response));
				completeStatisticRequest();
			},
			error: function (_, status) {
				if (status !== "abort") { hasRequestError = true; updateCompletedWorkCount(0); }
				completeStatisticRequest();
			}
		});
		if (window.__processingStatisticXhr && window.__processingStatisticXhr.readyState !== 4) {
			window.__processingStatisticXhr.abort();
		}
		if (window.__processingCompletedStatisticXhr && window.__processingCompletedStatisticXhr.readyState !== 4) {
			window.__processingCompletedStatisticXhr.abort();
		}
		if (processingPending === 0) {
			updateProcessingWorkCount(0);
		} else if (processingPending === 1) {
			window.__processingStatisticXhr = $.ajax({
				url: '/QuanLyCongViec/GetListPhanViec',
				type: "GET",
				data: requestSet.processingAll,
				cache: false,
				success: function (response) {
					if (statisticRequestId === window.__statusStatisticRequestId) {
						updateProcessingWorkCount(getTotalFromGridResponse(response));
					}
					completeStatisticRequest();
				},
				error: function (_, status) {
					if (status !== "abort") {
						hasRequestError = true;
						if (statisticRequestId === window.__statusStatisticRequestId) updateProcessingWorkCount(0);
					}
					completeStatisticRequest();
				}
			});
		} else {
			var processingAllTotal = null;
			var processingCompletedTotal = null;
			var processingFailed = false;
			function tryApplyProcessingTotal() {
				if (statisticRequestId !== window.__statusStatisticRequestId) return;
				if (processingFailed) {
					updateProcessingWorkCount(0);
					return;
				}
				if (processingAllTotal !== null && processingCompletedTotal !== null) {
					updateProcessingWorkCount(Math.max(0, processingAllTotal - processingCompletedTotal));
				}
			}
			window.__processingStatisticXhr = $.ajax({
				url: '/QuanLyCongViec/GetListPhanViec',
				type: "GET",
				data: requestSet.processingAll,
				cache: false,
				success: function (response) {
					processingAllTotal = getTotalFromGridResponse(response);
					tryApplyProcessingTotal();
					completeStatisticRequest();
				},
				error: function (_, status) {
					if (status !== "abort") {
						hasRequestError = true;
						processingFailed = true;
						tryApplyProcessingTotal();
					}
					completeStatisticRequest();
				}
			});
			window.__processingCompletedStatisticXhr = $.ajax({
				url: '/QuanLyCongViec/GetListPhanViec',
				type: "GET",
				data: requestSet.processingCompleted,
				cache: false,
				success: function (response) {
					processingCompletedTotal = getTotalFromGridResponse(response);
					tryApplyProcessingTotal();
					completeStatisticRequest();
				},
				error: function (_, status) {
					if (status !== "abort") {
						hasRequestError = true;
						processingFailed = true;
						tryApplyProcessingTotal();
					}
					completeStatisticRequest();
				}
			});
		}
	}
	function normalizeStatusTabKey(key){key=(key||"all").toString().toLowerCase();return["all","assigned","mytasks","choduyet","dangxuly","hoanthanh","chuaxacdinh"].indexOf(key)>=0?key:"all"}
	function setStatusTabActive(key){key=normalizeStatusTabKey(key);var $tabs=$("#mainTabs button[data-status-key]"),$active=$tabs.filter('[data-status-key="'+key+'"]');$tabs.removeClass("active").attr("aria-selected","false").attr("tabindex","-1");$active.addClass("active").attr("aria-selected","true").attr("tabindex","0");return key}
	function applyStatusTab(key, options) {
		options = $.extend({
			reloadGrid: true,
			persist: true
		}, options || {});
		key = setStatusTabActive(key);
		if (!options.keepIncoming || key!=="assigned") wmClearIncomingSelection();
		window.__currentStatusTab = key;
		window.__filterIsLanhDao = key === "choduyet" ? true : null;
		window.__filterIsXacNhan = key === "choduyet" ? false : null;
		if (typeof window.updateWorkStatusInfo === "function") {
			window.updateWorkStatusInfo(key);
		}
		if (options.persist) {
			try {
				localStorage.setItem(window.__statusStorageKey, key);
			} catch (e) {
			}
			if (window.WorkHistory) WorkHistory.rememberTab(key);
		}
		if (options.reloadGrid) {
			refreshGrid(0);
		}
		scheduleThongKeXuLyCongViec(80);
	}
	function getStoredStatusTabKey(){try{return normalizeStatusTabKey(localStorage.getItem(window.__statusStorageKey))}catch(e){return"all"}}
	function hasStoredStatusTab(){try{return localStorage.getItem(window.__statusStorageKey)!==null}catch(e){return false}}
	function setQuickToggleState(targetId,isOpen){var $btn=$('[data-target="#'+targetId+'"]');$btn.attr("aria-expanded",isOpen?"true":"false");$btn.find("[data-toggle-icon]").toggleClass("fa-chevron-down",!isOpen).toggleClass("fa-chevron-up",isOpen)}
	function hasQuickSearchText(){return $.trim($("#TextSearch").val()).length>0}
	function syncQuickSearchState(focusInput){var hasText=hasQuickSearchText(),$search=$("#wmQuickSearch");if(hasText){$search.addClass("show active")}else{$search.removeClass("active")}if(focusInput===true){$search.addClass("show");setTimeout(function(){$("#TextSearch").trigger("focus")},60)}}
	function toggleQuickSearch(){var $search=$("#wmQuickSearch");if(hasQuickSearchText()){$search.addClass("show active");$("#TextSearch").trigger("focus");return}if($search.hasClass("show")){$search.removeClass("show active");return}$search.addClass("show");setTimeout(function(){$("#TextSearch").trigger("focus")},60)}
	function executeQuickSearch(){syncQuickSearchState(false);refreshGrid(0);refreshStatisticIfNeeded(80)}
	function clearQuickSearch(){$("#TextSearch").val("");$("#wmQuickSearch").removeClass("show active");refreshGrid(0);refreshStatisticIfNeeded(80)}
	function openDateRangeFilter(){var $panel=$("#workFilterPanel");if(!$panel.length)return;var focusDate=function(){ensureQuickFilterLoaded();ensureAdvancedFilterLoaded();setQuickToggleState("workFilterPanel",true);$("#wmDateNavValue").attr("aria-expanded","true");setTimeout(function(){var $target=$("#FilterTuNgay");if($target.length){var $scrollHost=$("#wmRefinedView[data-focus-mode]").length?$("#wmRefinedView[data-focus-mode]"):$("html,body");var offset=$target.offset();if(offset){$scrollHost.stop(true).scrollTop(Math.max(0,offset.top-110))}var picker=$target.data("kendoDatePicker");if(picker&&picker.element){picker.element.trigger("focus")}else{$target.trigger("focus")}}},90)};if($panel.hasClass("show")){focusDate()}else{$panel.one("shown.bs.collapse.wmDateOpen",focusDate);$panel.collapse("show")}}
	$(document).off("keydown.wmSearch","#TextSearch").on("keydown.wmSearch","#TextSearch",function(e){if(e.key!=="Enter")return;e.preventDefault();executeQuickSearch()});
	// [02/12] ô tìm chỉ hiện khi cần: có tiêu điểm (bấm 🔍 / phím «/») → mở; rời ô mà trống → thu về nút 🔍
	$(document).off("focus.wmSearchMo","#TextSearch").on("focus.wmSearchMo","#TextSearch",function(){$("#wmQuickSearch").addClass("show")});
	$(document).off("blur.wmSearchMo","#TextSearch").on("blur.wmSearchMo","#TextSearch",function(){setTimeout(function(){if(!hasQuickSearchText()&&!$("#wmQuickSearch").find(":focus").length)$("#wmQuickSearch").removeClass("show active")},180)});
	$(function(){
		$("#wmQuickSearch").toggleClass("show active",hasQuickSearchText());
		// ô tìm THU/MỞ TẠI CHỖ: chuyển cụm tìm lên ngay sau khoảng ngày (cùng dòng tiêu đề); nút 🔍 bên trái = bật/tắt
		var $q=$("#wmQuickSearch");if($q.length&&!$q.prev().is("#wmDateRangeInfo"))$q.insertAfter("#wmDateRangeInfo");
	});
	$(document).off("input.wmSearch","#TextSearch").on("input.wmSearch","#TextSearch",function(){var hasText=hasQuickSearchText();$("#wmQuickSearch").toggleClass("active",hasText).toggleClass("show",hasText||$("#TextSearch").is(":focus"))});
	// Trả trang về đầu, không dùng scrollIntoView hay offset của tab.
	// Reset cả ancestor overflow:hidden nếu trình duyệt đã cuộn nó do focus.
	function scrollMainTabsToTop() {
		var topbar = document.getElementById("wmTopbar");
		if (!topbar) return;
		requestAnimationFrame(function () {
			if (!topbar.isConnected) return;
			var root = document.scrollingElement || document.documentElement;
			function resetVerticalScroll(host) {
				$(host).stop(true);
				if (!host.scrollTop) return;
				// Giữ vị trí ngang và không thay đổi overflow/height của layout.
				host.scrollTo({ top: 0, left: host.scrollLeft, behavior: "instant" });
			}
			// Chỉ cuộn các phần tử chứa header, không chạm vào grid, cây hay menu ngang.
			for (var host = topbar.parentElement; host && host !== root; host = host.parentElement) {
				resetVerticalScroll(host);
			}
			$("html,body").stop(true);
			resetVerticalScroll(root);
		});
	}
	$(document).off("click.wmStatus","#mainTabs button[data-status-key]").on("click.wmStatus","#mainTabs button[data-status-key]",function(e){e.preventDefault();window.__defaultStatusTabSelected=true;window.__warningWorkId=null;var key=$(this).attr("data-status-key");if(window.__headerAssignedEntry && key!==window.__headerWorkTab){window.__headerAssignedEntry=false;var url=new URL(window.location.href);url.searchParams.delete("workTab");history.replaceState(history.state,"",url.pathname+url.search+url.hash)}if(key==="all")clearPendingPersonFilter(false);applyStatusTab(key);scrollMainTabsToTop()});
	$(document).off("click.workRowHistory","#gridData .btn-group .btn,#gridData [data-file-indicator],#gridData [data-duan-id]").on("click.workRowHistory","#gridData .btn-group .btn,#gridData [data-file-indicator],#gridData [data-duan-id]",function(){
		var grid=$("#gridData").data("kendoGrid"),$row=$(this).closest("tr"),item=grid&&$row.length?grid.dataItem($row):null;
		if(!item||!window.WorkHistory)return;
		var action=$(this).attr("title")||$(this).attr("aria-label")||"row-action";
		WorkHistory.rememberAction(item.Id||item.id,action);
	});
	/* 13/12/2026 P1-C Đợt 2 (chủ dự án «Làm Đợt 2»): lưới «Công việc» mặc định ~8 cột chính — Tên công việc · Người thực hiện · Dự án · Dự kiến xong ·
	   Trạng thái · Tiến độ · Ưu tiên/Rủi ro · Xử lý (+ ảnh đại diện, cột thao tác). Cột khác bật / tắt ở menu cột (mũi tên đầu cột) hoặc nút «Cột»;
	   lựa chọn nhớ theo tài khoản (localStorage sbPvCot:<user>), «Về mặc định» trong khung chọn cột. Không đổi dữ liệu / bộ lọc. */
	(function(){
		var MAC_DINH={Avatar:1,TenCongViec:1,NguoiThucHien:1,DuAn:1,DuKienDenNgay:1,TinhTrangCV:1,TienDo:1,Priority:1,ActionHtml:1};
		var BO_QUA={CountFiles:1,ThucTeDenNgay:1};
		var KHOA="sbPvCot:"+(document.documentElement.getAttribute("data-sb-user")||"").toLowerCase();
		function doc(){try{return JSON.parse(localStorage.getItem(KHOA)||"null")}catch(e){return null}}
		function ghi(m){try{if(m)localStorage.setItem(KHOA,JSON.stringify(m));else localStorage.removeItem(KHOA)}catch(e){}}
		function cot(g){return g.columns.filter(function(c){return c.field&&!BO_QUA[c.field]})}
		function ten(c){return $("<div>").html(c.title||c.field).text().trim()||c.field}
		function apDung(g){var m=doc()||MAC_DINH;g.__sbPvCotDangAp=true;try{cot(g).forEach(function(c){var hien=!!m[c.field];if(hien&&c.hidden)g.showColumn(c.field);else if(!hien&&!c.hidden)g.hideColumn(c.field)})}finally{g.__sbPvCotDangAp=false}}
		function luuTuLuoi(g){if(g.__sbPvCotDangAp)return;var m={};cot(g).forEach(function(c){if(!c.hidden)m[c.field]=1});ghi(m);veNut(g)}
		function soHien(g){return cot(g).filter(function(c){return !c.hidden&&c.field!=="Avatar"}).length}
		function veNut(g){var $n=$("#sbPvCotNut");if($n.length)$n.find("b").text(soHien(g)+"/"+cot(g).filter(function(c){return c.field!=="Avatar"}).length)}
		function moChon(g){
			if($(".sb-pvcot").length)return;
			var $n=$("<div class='sb-pvcot' role='dialog' aria-modal='true' aria-label='Chọn cột hiển thị'><div class='sb-pvcot__hop'><div class='sb-pvcot__dau'><b><i class='fas fa-columns' aria-hidden='true'></i> Cột hiển thị</b>"+
				"<button type='button' class='btn btn-light border' data-dong title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i><span class='sr-only'>Đóng</span></button></div><div class='sb-pvcot__ds'>"+
				cot(g).filter(function(c){return c.field!=="Avatar"}).map(function(c){return "<label><input type='checkbox' data-f='"+c.field+"'"+(c.hidden?"":" checked")+"> "+$("<div>").text(ten(c)).html()+(MAC_DINH[c.field]?" <small>mặc định</small>":"")+"</label>"}).join("")+
				"</div><div class='sb-pvcot__chan'><button type='button' class='btn btn-light border' data-macdinh><i class='fas fa-undo' aria-hidden='true'></i> Về mặc định</button><button type='button' class='btn btn-light border' data-dong>Xong</button></div></div></div>").appendTo("body");
			function dong(){$n.remove();$(document).off("keydown.sbpvcot")}
			$n.on("click",function(e){if(e.target===this||$(e.target).closest("[data-dong]").length)dong()})
			  .on("change","[data-f]",function(){var f=this.getAttribute("data-f");if(this.checked)g.showColumn(f);else g.hideColumn(f)})
			  .on("click","[data-macdinh]",function(){ghi(null);apDung(g);veNut(g);$n.find("[data-f]").each(function(){this.checked=!!MAC_DINH[this.getAttribute("data-f")]})});
			$(document).on("keydown.sbpvcot",function(e){if(e.key==="Escape"){e.preventDefault();e.stopPropagation();dong()}});
			$n.find("[data-dong]").first().focus();
		}
		function gan(g){
			if(g.__sbPvCot)return;g.__sbPvCot=true;
			apDung(g);
			g.bind("columnShow",function(){luuTuLuoi(g)});g.bind("columnHide",function(){luuTuLuoi(g)});
			// nút «Cột n/m» gắn ngay trên lưới (không đụng thanh công cụ sẵn có)
			if(!$("#sbPvCotNut").length)$("<div class='sb-pvcot-thanh'><button type='button' id='sbPvCotNut' class='btn btn-light border' title='Chọn cột hiển thị của lưới Công việc'><i class='fas fa-columns' aria-hidden='true'></i> Cột <b></b></button></div>").insertBefore(g.wrapper);
			$("#sbPvCotNut").off("click.sbpvcot").on("click.sbpvcot",function(){moChon(g)});
			veNut(g);
		}
		(function cho(n){var g=$("#gridData").data("kendoGrid");if(g)return gan(g);if(n<200)setTimeout(function(){cho(n+1)},100)})(0);
		if(!document.getElementById("sbPvCotCss"))$("<style id='sbPvCotCss'>"+
			".sb-pvcot-thanh{display:flex;justify-content:flex-end;margin:0 0 6px}"+
			".sb-pvcot-thanh .btn{display:inline-flex;align-items:center;gap:6px;min-height:var(--sb-nut,41px);min-width:max-content;padding:0 12px;border-radius:var(--sb-bo-o,8px)}"+
			".sb-pvcot-thanh .btn b{font-weight:600;color:var(--primary-color)}"+
			".sb-pvcot{position:fixed;inset:0;z-index:10070;display:flex;align-items:center;justify-content:center;padding:16px;background:rgba(0,0,0,.35)}"+
			".sb-pvcot__hop{width:min(440px,100%);max-height:86vh;display:flex;flex-direction:column;background:var(--bg-color-white,#fff);color:var(--text-color,inherit);border-radius:var(--sb-bo-khung,10px);box-shadow:0 12px 32px rgba(0,0,0,.22)}"+
			".sb-pvcot__dau{display:flex;align-items:center;justify-content:space-between;height:var(--sb-cao-thanh,62px);padding:0 16px;border-bottom:1px solid var(--border-color,#e5e7eb)}"+
			".sb-pvcot__dau .btn{width:var(--sb-nut,41px);height:var(--sb-nut,41px);padding:0}"+
			".sb-pvcot__ds{overflow-y:auto;padding:8px 16px}"+
			".sb-pvcot__ds label{display:flex;align-items:center;gap:10px;min-height:var(--sb-nut,41px);margin:0;cursor:pointer}"+
			".sb-pvcot__ds input{width:18px;height:18px;accent-color:var(--primary-color)}"+
			".sb-pvcot__ds small{margin-left:auto;color:var(--text-muted,#6b7280)}"+
			".sb-pvcot__chan{display:flex;justify-content:flex-end;gap:8px;padding:10px 16px;border-top:1px solid var(--border-color,#e5e7eb)}"+
			".sb-pvcot__chan .btn{min-height:var(--sb-nut,41px);min-width:max-content}"+
			"@media (max-width:767.98px){.sb-pvcot{padding:0;align-items:stretch}.sb-pvcot__hop{width:100%;max-height:none;border-radius:0}.sb-pvcot__chan{display:grid;grid-template-columns:1fr 1fr}}"+
			"</style>").appendTo("head");
	})();

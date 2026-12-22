/* Điện thoại: mỗi công việc một thẻ (trạng thái, hạn, tên việc, dự án, tiến độ, người làm – người kiểm tra, nút xử lý) */
(function ($) {
	var mobile = window.matchMedia("(max-width: 767.98px)"), ganVao = null;
	function E(v) { return kendo.htmlEncode(v == null ? "" : String(v)); }
	function han(x) {
		if (Number(x.TrangThaiId) === 6) return x.ThucTeDenNgay ? ["", "Xong " + kendo.toString(kendo.parseDate(x.ThucTeDenNgay), "dd/MM")] : null;
		var d = x.DuKienDenNgay && kendo.parseDate(x.DuKienDenNgay);
		if (!d) return null;
		var nay = new Date(), n = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(nay.getFullYear(), nay.getMonth(), nay.getDate())) / 864e5);
		return n < 0 ? ["tre", "Trễ " + -n + " ngày"] : n === 0 ? ["gan", "Hạn hôm nay"] : n <= 3 ? ["gan", "Còn " + n + " ngày"] : ["", "Hạn " + kendo.toString(d, "dd/MM")];
	}
	function nguoi(ten, vai, thieu) {
		return "<span class='wmc-p" + (ten ? "" : " is-none") + "'><i aria-hidden='true'>" + E(ten ? ten.trim().split(/\s+/).pop().charAt(0).toUpperCase() : "?") + "</i><span><small>" + vai + "</small>" + E(ten || thieu) + "</span></span>";
	}
	function the(x) {
		var st = wmGridStatusStyle(x), h = han(x), pt = Math.max(0, Math.min(100, Number(x.TienDo) || 0)), dung = Number(x.TongThoiGianThucHien) || 0, dk = Number(x.GioCongDuKien) || 0;
		var so = function (v) { return kendo.toString(v, "0.##"); };
		var viec = x.IsLanhDao && !x.IsXacNhan ? ["fa-check", "Duyệt"] : Number(x.TrangThaiId) === 4 ? ["fa-user-check", "Duyệt hoàn thành"] : Number(x.TrangThaiId) === 6 ? ["fa-eye", "Xem kết quả"] : ["fa-pen", "Báo cáo"];
		return "<div class='wmc' data-tone='" + E(st.tone) + "'>" +
			"<div class='wmc-top'><span class='wmc-st'><i class='" + E(st.icon) + "' aria-hidden='true'></i>" + E(st.label) + "</span>" +
			(window.RenderTaskBadges ? RenderTaskBadges(x, { cho: "dau" }) + RenderTaskBadges(x, { cho: "cuoi" }) : "") +   // 15/12/2026: huy hiệu dùng chung
			(h ? "<span class='wmc-han' data-h='" + h[0] + "'>" + E(h[1]) + "</span>" : "") + "</div>" +
			"<a role='button' tabindex='0' class='wmc-ten' data-tt='" + E(x.Id) + "'>" + E(x.TenCongViec) + "</a>" +
			(x.DuAn ? "<div class='wmc-da'><i class='fas fa-briefcase' aria-hidden='true'></i>" + E($("<i>").html(x.DuAn).text()) + "</div>" : "") +
			"<div class='wmc-td'><i><em style='width:" + pt + "%'></em></i><b>" + so(pt) + "%</b><span" + (dk > 0 && dung > dk ? " class='is-over'" : "") + ">" + so(dung) + (dk ? "/" + so(dk) : "") + " giờ</span></div>" +
			"<div class='wmc-ng'>" + nguoi(x.NguoiThucHien, "Thực hiện", "Chưa giao") + nguoi(x.NguoiKiemTra, "Kiểm tra", "Chưa có") + "</div>" +
			(x.ActionHtml ? "<div class='wmc-xl'>" + x.ActionHtml + "</div>" : "") +
			"<div class='wmc-act'><button type='button' class='wmc-main' data-sua='" + E(x.Id) + "'><i class='fas " + viec[0] + "' aria-hidden='true'></i>" + viec[1] + "</button>" +
			(Number(x.SoCongViecCon) > 0 ? "<button type='button' data-xem='" + E(x.Id) + "' title='Việc con' aria-label='" + x.SoCongViecCon + " việc con'><i class='fas fa-sitemap' aria-hidden='true'></i>" + Number(x.SoCongViecCon) + "</button>" : "") +
			(Number(x.CountFiles) > 0 ? "<button type='button' data-xem='" + E(x.Id) + "' title='Tệp đính kèm' aria-label='" + x.CountFiles + " tệp đính kèm'><i class='fas fa-paperclip' aria-hidden='true'></i>" + Number(x.CountFiles) + "</button>" : "") +
			/* 06/12/2026 «thấy tệp ở đâu chia sẻ được ở đó» — chia sẻ tệp của việc vào Hồ sơ dùng chung người nhận (site.js sbChiaSeTepCv) */
			(Number(x.CountFiles) > 0 && typeof window.sbChiaSeTepCv === "function" ? "<button type='button' class='wmc-cs' data-chiase='" + E(x.Id) + "' title='Chia sẻ tệp cho người khác' aria-label='Chia sẻ tệp đính kèm'><i class='fas fa-share-alt' aria-hidden='true'></i></button>" : "") +
			"<button type='button' class='wmc-mo' data-qx-mo='" + E(x.Id) + "' title='Xử lý ngay trên danh sách' aria-label='Mở khung xử lý' aria-expanded='false'><i class='fas fa-chevron-down' aria-hidden='true'></i>Xử lý</button>" +
			"<button type='button' data-ls='" + E(x.Id) + "' title='Lịch sử' aria-label='Lịch sử công việc'><i class='fas fa-history' aria-hidden='true'></i></button>" +
			(typeof wmCanDeleteWork === "function" && wmCanDeleteWork(x) ? "<button type='button' class='is-del' data-xoa='" + E(x.Id) + "' title='Xoá' aria-label='Xoá công việc'><i class='fas fa-trash-alt' aria-hidden='true'></i></button>" : "") + "</div></div>";
	}
	function ve() {
		var g = $("#gridData").data("kendoGrid");
		if (!g) return;
		g.wrapper.toggleClass("is-wmc", mobile.matches);
		g.tbody.find("> tr > td.wmc-cell").remove();
		if (!mobile.matches) return;
		g.tbody.find("> tr[data-uid]").each(function () {
			var x = g.dataItem(this);
			if (x) $("<td class='wmc-cell'>").html(the(x)).appendTo(this);
		});
	}
	function gan() {
		var g = $("#gridData").data("kendoGrid");
		if (!g) return setTimeout(gan, 150);
		if (ganVao === g) return;
		ganVao = g;
		g.bind("dataBound", ve);
		ve();
	}
	$(gan);
	if (mobile.addEventListener) mobile.addEventListener("change", ve);
	$(document).off(".wmc")
		.on("click.wmc keydown.wmc", ".wmc-ten", function (e) { if (e.type === "keydown" && e.key !== "Enter") return; e.stopPropagation(); openWorkSummary(e, this.getAttribute("data-tt")); })
		.on("click.wmc", ".wmc [data-sua]", function (e) { e.stopPropagation(); suaThongTinNew(this.getAttribute("data-sua")); })
		.on("click.wmc", ".wmc [data-xem]", function (e) { e.stopPropagation(); xemThongTinNew(this.getAttribute("data-xem")); })
		.on("click.wmc", ".wmc [data-chiase]", function (e) { e.stopPropagation(); window.sbChiaSeTepCv(this.getAttribute("data-chiase"), { ten: $(this).closest(".wmc").find(".wmc-ten").text() }); })
		.on("click.wmc", ".wmc [data-ls]", function (e) { e.stopPropagation(); xemLichSuCongViecNew(this.getAttribute("data-ls")); })
		.on("click.wmc", ".wmc [data-xoa]", function (e) { e.stopPropagation(); xoaThongTinNew(this.getAttribute("data-xoa")); });
})(jQuery);

/* =====================================================================
 sb-mau-thanhtoan.js (04/12/2026) — HÀM DÙNG CHUNG của bộ 3 màn thanh toán (mẫu QuanLyTamUng):
   Tạm ứng (/QuanLyTamUng), Đề nghị thanh toán (/QuanLyDeNghiThanhToan), Thanh toán tạm ứng (/QuanLyThanhToanTamUng).
 Chỉ gồm các hàm GIỐNG HỆT NHAU ở cả 3 view (tách nguyên văn, không sửa logic). Hàm là toàn cục như trước vì
 lưới Kendo / nút trong view gọi theo tên; biến trạng thái (payRows, payTreeFilter, ...) vẫn khai báo trong từng view.
 Hàm khác nhau giữa các màn (payInfo, renderPayStats, loadPayRows, ...) vẫn nằm trong view.
 ===================================================================== */

    function payEnc(v) { return kendo.htmlEncode(v == null ? "" : String(v)); }

    function payNorm(v) { return String(v || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase().trim(); }

    function payPick(row, names) {
        for (var i = 0; i < names.length; i++) {
            var v = row[names[i]];
            if (v != null && String(v).trim() !== "" && String(v) !== PAY_EMPTY_GUID) return String(v).trim();
        }
        return "";
    }

    function parsePaymentAmount(value) {
        if (value == null || value === "") return 0;
        if (typeof value === "number") return isNaN(value) ? 0 : value;
        var text = String(value).trim().replace(/\s/g, "").replace(/₫|đ|vnd/gi, "");
        if (!text) return 0;
        if (/^-?\d{1,3}(\.\d{3})+$/.test(text)) text = text.replace(/\./g, "");
        else if (/^-?\d{1,3}(,\d{3})+$/.test(text)) text = text.replace(/,/g, "");
        else if (text.indexOf(",") >= 0 && text.indexOf(".") >= 0) {
            text = text.lastIndexOf(",") > text.lastIndexOf(".") ? text.replace(/\./g, "").replace(",", ".") : text.replace(/,/g, "");
        } else text = text.replace(",", ".");
        var n = parseFloat(text);
        return isNaN(n) ? 0 : n;
    }

    function getPaymentRows(response) {
        if (!response) return [];
        if (Array.isArray(response)) return response;
        if (Array.isArray(response.Data)) return response.Data;
        if (response.Data && Array.isArray(response.Data.Data)) return response.Data.Data;
        if (response.Data && response.Data.Data && Array.isArray(response.Data.Data.Data)) return response.Data.Data.Data;
        if (response.Result && Array.isArray(response.Result.Data)) return response.Result.Data;
        if (Array.isArray(response.Items)) return response.Items;
        return [];
    }

    function getPaymentTotal(response) {
        var t = response && (response.Total != null ? response.Total : response.total);
        if (t == null && response && response.Data) t = response.Data.Total != null ? response.Data.Total : response.Data.TotalRow;
        var n = Number(t);
        return isFinite(n) ? n : null;
    }

    function payMoneyShort(n) {
        n = Number(n) || 0;
        var a = Math.abs(n);
        if (a >= 1e9) return kendo.toString(n / 1e9, "n2") + " tỷ";
        if (a >= 1e6) return kendo.toString(n / 1e6, "n1") + " tr";
        return kendo.toString(n, "n0") + " đ";
    }

    function payPath(row) {
        var p = payInfo(row);
        return payHasUnit ? [p.unit || PAY_NONE.unit, p.dept, p.person] : [p.dept, p.person];
    }

    function payMatchTree(row) {
        if (!payTreeFilter) return true;
        var path = payPath(row);
        return payTreeFilter.path.every(function (x, i) { return path[i] === x; });
    }

    function payMatchProject(row) { return !payProjectFilter || payInfo(row).project === payProjectFilter.name; }

    function payMatchKpi(row) { return !payKpiFilter || !!payInfo(row)[payKpiFilter]; }

    function payScopeRows() { return payRows.filter(function (r) { return payMatchTree(r) && payMatchProject(r); }); }

    function payVisibleRows() { return payRows.filter(function (r) { return payMatchTab(r) && payMatchTree(r) && payMatchProject(r) && payMatchKpi(r); }); }

    function payHasLocalFilter() { return !!(payTreeFilter || payProjectFilter || payKpiFilter); }

    function payKyRange(kind) {
        var n = new Date(), from, to = new Date(n.getFullYear(), n.getMonth(), n.getDate());
        if (kind === "month") from = new Date(n.getFullYear(), n.getMonth(), 1);
        else if (kind === "lastmonth") { from = new Date(n.getFullYear(), n.getMonth() - 1, 1); to = new Date(n.getFullYear(), n.getMonth(), 0); }
        else if (kind === "quarter") from = new Date(n.getFullYear(), Math.floor(n.getMonth() / 3) * 3, 1);
        else from = new Date(n.getFullYear(), 0, 1);
        return [from, to];
    }

    function setPayPeriod(kind) {
        if (kind === "all") { $("#FilterTuNgay").data("kendoDatePicker").value(null); $("#FilterDenNgay").data("kendoDatePicker").value(null); refreshGrid(); return; }
        var n = new Date(), from, to = new Date(n.getFullYear(), n.getMonth(), n.getDate());
        if (kind === "month") from = new Date(n.getFullYear(), n.getMonth(), 1);
        else if (kind === "lastmonth") { from = new Date(n.getFullYear(), n.getMonth() - 1, 1); to = new Date(n.getFullYear(), n.getMonth(), 0); }
        else if (kind === "quarter") from = new Date(n.getFullYear(), Math.floor(n.getMonth() / 3) * 3, 1);
        else from = new Date(n.getFullYear(), 0, 1);
        $("#FilterTuNgay").data("kendoDatePicker").value(from);
        $("#FilterDenNgay").data("kendoDatePicker").value(to);
        refreshGrid();
    }

    function gridData_RequestStart(e) { if (e.type === "read") $("#payLoading").removeClass("d-none"); }

    function gridData_Error(e) {
        $("#payLoading").addClass("d-none");
        if (typeof xoFunc !== "undefined" && typeof xoFunc.onErrorGrid === "function") xoFunc.onErrorGrid(e);
    }

    function getListIdSelected() {
        var grid = $("#gridData").data("kendoGrid");
        return grid ? grid.selectedKeyNames() : [];
    }

    function onGridChange() {
        var n = getListIdSelected().length;
        $("#btnXoaThongTin").toggleClass("d-none", n === 0);
    }

    function payTone(name) {
        var h = 0, s = String(name || "");
        for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0;
        return PAY_AVATAR_TONES[h % PAY_AVATAR_TONES.length];
    }

    function payInitials(name) {
        var p = String(name || "").trim().split(/\s+/);
        return payEnc(((p[0] || "").charAt(0) + (p.length > 1 ? p[p.length - 1].charAt(0) : "")).toUpperCase() || "?");
    }

    function renderPayNgay(d) {
        var day = payInfo(d).date;
        if (!day) return "<span class='text-muted'>—</span>";
        return "<span class='font-weight-bold text-body'>" + kendo.toString(day, "dd/MM/yyyy") + "</span><small class='d-block text-muted'>" + kendo.toString(day, "HH:mm") + "</small>";
    }

    function renderPayNguoi(d) {
        var p = payInfo(d), name = payPick(d, payFields.person);
        if (!name) return "<span class='small text-muted font-italic'>Chưa có người đề nghị</span>";
        return "<span class='d-flex align-items-center' title='" + payEnc(name + " – " + p.dept) + "'>" +
            "<span class='rounded-circle text-white font-weight-bold flex-shrink-0 mr-2 " + payTone(name) + "' data-avatar aria-hidden='true'>" + payInitials(name) + "</span>" +
            "<span class='overflow-hidden'><span class='d-block font-weight-bold text-body text-truncate'>" + payEnc(name) + "</span>" +
            "<small class='d-block text-muted text-truncate'><i class='fas fa-users mr-1' aria-hidden='true'></i>" + payEnc(p.dept) + "</small></span></span>";
    }

    function renderPayNoiDung(d) {
        if (!d.LyDo) return "<span class='small text-muted font-italic'>Không có nội dung</span>";
        return "<span class='d-block text-body text-truncate' title='" + payEnc(d.LyDo) + "'>" + payEnc(d.LyDo) + "</span>";
    }

    function renderPayTien(d) {
        var n = payInfo(d).amount;
        return "<span class='font-weight-bold text-nowrap " + (n < 0 ? "text-danger" : "text-success") + "'>" + kendo.toString(n, "n0") + " <small class='text-muted'>đ</small></span>";
    }

    function showGridFullText(title, content) {
        $("<div></div>").kendoDialog({
            width: Math.min(560, window.innerWidth - 32),
            title: title || "Chi tiết",
            content: "<div class='text-body text-break'>" + kendo.htmlEncode(content || "Không có dữ liệu").replace(/\r?\n/g, "<br />") + "</div>",
            actions: [{ text: "Đóng", primary: true }],
            modal: true,
            closable: true,
            close: function () { var self = this; setTimeout(function () { self.destroy(); }, 0); }
        }).data("kendoDialog").open();
    }

    function payChip(icon, tone, text, onclick) {
        return '<span class="badge badge-pill badge-light border font-weight-normal text-wrap text-left py-1 pl-2 pr-1 mr-2 mb-1">' +
            '<i class="' + icon + ' ' + tone + ' mr-1" aria-hidden="true"></i><span class="text-body">' + payEnc(text) + '</span>' +
            '<button type="button" class="btn btn-link btn-sm text-muted p-0 ml-2" onclick="' + onclick + '" title="Bỏ điều kiện này" aria-label="Bỏ điều kiện ' + payEnc(text) + '"><i class="fas fa-times-circle" aria-hidden="true"></i></button></span>';
    }

    function renderPayChips() {
        var html = "";
        if (payTreeFilter) html += payChip("fas fa-sitemap", "text-primary", payTreeFilter.label, "selectPayTreeNode(null)");
        if (payProjectFilter) html += payChip("fas fa-project-diagram", "text-info", payProjectFilter.label, "selectPayProject(null)");
        if (payKpiFilter) html += payChip("fas fa-chart-bar", "text-danger", PAY_KPI_LABEL[payKpiFilter], "selectPayKpi('all')");
        $("#payChipList").html(html);
        $("#payChips").toggleClass("d-none", !html).toggleClass("d-flex", !!html);
        setTimeout(resizePayGrid, 0);
    }

    function clearPayScope() {
        payTreeFilter = null; payProjectFilter = null; payKpiFilter = null;
        payRenderAll(true);
    }

    function selectPayProject(name) {
        payProjectFilter = name ? { name: name, label: "Dự án › " + name } : null;
        payRenderAll(true);
    }

    function selectPayTreeNode(node) {
        payTreeFilter = node;
        if (node) for (var i = 1; i < node.path.length; i++) payTreeOpen[node.path.slice(0, i).join("|")] = true;
        payRenderAll(true);
    }

    function togglePayTree() {
        payTreeCollapsed = !payTreeCollapsed;
        try { localStorage.setItem("smartbee.pay.tree.collapsed", payTreeCollapsed ? "1" : "0"); } catch (e) { }
        applyPayTreeState();
    }

    function payColor(cls) {
        var probe = document.createElement("span");
        probe.className = cls + " d-none";
        document.body.appendChild(probe);
        var c = getComputedStyle(probe).color;
        probe.remove();
        return c;
    }

    function syncPayRankButtons() {
        $("[data-pay-rank]").each(function () {
            var on = $(this).attr("data-pay-rank") === payRankBy;
            $(this).toggleClass("active", on).attr("aria-pressed", on);
        });
    }

    function payRankClick(index) {
        var g = ($("#payRank").data("items") || [])[index];
        if (!g) return;
        if (payRankBy === "project") { selectPayProject(g.name); return; }
        var path = payRankBy === "dept"
            ? (payHasUnit ? [g.unit || PAY_NONE.unit, g.name] : [g.name])
            : (payHasUnit ? [g.unit || PAY_NONE.unit, g.dept, g.name] : [g.dept, g.name]);
        selectPayTreeNode({ path: path, label: path.join(" › ") });
    }

    function togglePaySide() {
        paySideHidden = !paySideHidden;
        try { localStorage.setItem("smartbee.pay.side.hidden", paySideHidden ? "1" : "0"); } catch (e) { }
        applyPaySideState();
        if (!paySideHidden) renderPayCharts();
    }

    function xemThongTin() {
        var ids = getListIdSelected();
        if (!checkMultiSelectInGrid(ids)) return;
        xemThongTinNew(ids[0]);
    }

    function suaThongTin() {
        var ids = getListIdSelected();
        if (!checkMultiSelectInGrid(ids)) return;
        suaThongTinNew(ids[0]);
    }

window.QCVPRO = (function () {
    'use strict';
    const state = {
        currentViewId: null,
        currentPopup: null,
        currentBoardUrl: '/QuanLyCongViecPro/KanbanBoard',
        currentControllerUrl: '/QuanLyCongViecPro',
        userDropdownUrl: '/TaiKhoan/GetList_Combobox',
        currentCongViecId: null,
        currentRootId: null,
        currentUser: {
            userId: null,
            userName: null,
            isTruongPhong: false,
            isCEO: false
        },
        ui: {
            onlyNeedApprove: false,
            dashboardFilter: 'all'
        }
    };
    let autoScrollTimer = null;
    let boardRequest = null;
    let boardRequestVersion = 0;
    let dragEnabled = false;
    let autoScrollViewId = null;
    let autoScrollClientX = 0;
    let autoScrollDragging = false;
    /* =========================
       UTILS
       ========================= */
    function toBool(value) {
        if (typeof value === 'boolean') return value;
        if (typeof value === 'number') return value === 1;
        if (typeof value === 'string') {
            const v = value.trim().toLowerCase();
            return v === 'true' || v === '1' || v === 'yes';
        }
        return false;
    }
    function htmlEncode(value) {
        return $('<div/>').text(value ?? '').html();
    }
    function escapeHtml(text) {
        return $('<div/>').text(text ?? '').html();
    }
    function normalizeString(value) {
        return String(value || '').trim();
    }
    function normalizeItemType(itemType) {
        return normalizeString(itemType).toUpperCase();
    }
    function isMainType(itemType) {
        return normalizeItemType(itemType) === 'MAIN';
    }
    function isDetailType(itemType) {
        return normalizeItemType(itemType) === 'DETAIL';
    }
    function isTestType(itemType) {
        const t = normalizeItemType(itemType);
        return t === 'LAST_TEST' || t === 'TEST';
    }
    function isFixType(itemType) {
        const t = normalizeItemType(itemType);
        return t === 'LAST_FIX' || t === 'FIX' || t === 'ERROR' || t === 'FIX_ERROR';
    }
    function isResponseSuccess(rs) {
        // 06/12/2026: XacNhanNhanh thành công trả Success = Data = Id việc (chuỗi GUID) → trước đây báo lỗi dù đã xác nhận
        var laId = function (v) { return typeof v === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(v); };
        return !!(rs && (rs.Success === true || rs.success === true || rs.Data === true || (laId(rs.Success) && rs.Success === rs.Data)));
    }
    function getResponseMessage(rs, defaultMessage) {
        return rs?.Message || rs?.message || defaultMessage || '';
    }
    function debounce(fn, delay) {
        let timer = null;
        return function () {
            const context = this;
            const args = arguments;
            clearTimeout(timer);
            timer = setTimeout(function () {
                fn.apply(context, args);
            }, delay);
        };
    }
    function notifySuccess(message) {
        if (window.showToastSuccess) {
            window.showToastSuccess(message || 'Thành công');
            return;
        }
        console.log(message || 'Thành công');
    }
    function notifyError(message) {
        if (window.showToastError) {
            window.showToastError(message || 'Có lỗi xảy ra');
            return;
        }
        alert(message || 'Có lỗi xảy ra');
    }
    function notifyWarning(message) {
        if (window.showToastWarning) {
            window.showToastWarning(message || 'Cảnh báo');
            return;
        }
        alert(message || 'Cảnh báo');
    }
    function buildLoading(text) {
        return `
            <div class="d-flex align-items-center justify-content-center p-4">
                <div class="text-center">
                    <div class="spinner-border text-primary"></div>
                    <div class="small text-muted mt-2">${htmlEncode(text || 'Đang tải dữ liệu...')}</div>
                </div>
            </div>`;
    }
    function confirmAction(message, onYes) {
        if (window.kendo && kendo.confirm) {
            kendo.confirm(`<div class="p-4">${htmlEncode(message || 'Bạn có chắc chắn?')}</div>`)
                .done(function () {
                    if (typeof onYes === 'function') onYes();
                });
            return;
        }
        if (window.confirm(message || 'Bạn có chắc chắn?')) {
            if (typeof onYes === 'function') onYes();
        }
    }
    function destroyKendoControl($input) {
        if (!$input || !$input.length) return;
        const ddl = $input.data('kendoDropDownList');
        const combo = $input.data('kendoComboBox');
        const dt = $input.data('kendoDateTimePicker');
        if (ddl) ddl.destroy();
        if (combo) combo.destroy();
        if (dt) dt.destroy();
        $input.removeAttr('data-role');
        $input.show();
    }
    function getCurrentUserFromDom() {
        return {
            userId: $('#qcvUserId').val() ? String($('#qcvUserId').val()).trim() : null,
            userName: $('#qcvUserName').val() ? String($('#qcvUserName').val()).trim() : null,
            isTruongPhong: toBool($('#qcvIsTruongPhong').val()),
            isCEO: toBool($('#qcvIsCEO').val())
        };
    }
    function getControllerUrl() {
        return state.currentControllerUrl;
    }
    function getViewRoot(viewId) {
        return $('#' + viewId);
    }
    function getBoardWrap(viewId) {
        return $('#qcvBoardWrap_' + viewId);
    }
    function getDropDownValue(selector) {
        const ddl = $(selector).data('kendoDropDownList');
        if (ddl) return ddl.value() || '';
        const combo = $(selector).data('kendoComboBox');
        if (combo) return combo.value() || '';
        return $(selector).val() || '';
    }
    function getDateTimeValue(selector) {
        const widget = $(selector).data('kendoDateTimePicker');
        return widget ? widget.value() : null;
    }
    function getPopupDuAnId() {
        const ddl = $('#qcvDuAnId').data('kendoDropDownList');
        if (ddl) return ddl.value() || '';
        return $('#qcvDuAnId').val() || '';
    }
    function getDuAnId(viewId) {
        return getDropDownValue('#ddlDuAn_' + viewId);
    }
    function getNguoiThucHienId(viewId) {
        return getDropDownValue('#ddlNguoiThucHien_' + viewId);
    }
    function getNguoiKiemTraId(viewId) {
        return getDropDownValue('#ddlNguoiKiemTra_' + viewId);
    }
    function getAssignTo(viewId) {
        return getDropDownValue('#ddlAssignTo_' + viewId);
    }
    function getNam(viewId) {
        return getDropDownValue('#ddlNam_' + viewId);
    }
    function getKeyword(viewId) {
        return ($('#txtKeyword_' + viewId).val() || '').trim();
    }
    function getLoaiHienThi(viewId) {
        const showMain = $('#chkMain_' + viewId).is(':checked');
        const showDetail = $('#chkDetail_' + viewId).is(':checked');
        if (showMain && showDetail) return 'ALL';
        if (showMain) return 'MAIN';
        if (showDetail) return 'DETAIL';
        return 'ALL';
    }
    function getAnHoanThanh(viewId) {
        const showOpen = $('#chkOpen_' + viewId).is(':checked');
        const showDone = $('#chkDone_' + viewId).is(':checked');
        // anHoanThanh = 1 nghĩa là ẩn hoàn thành
        if (showOpen && !showDone) return 1;
        return 0;
    }
    function setCongViecId(value) {
        state.currentCongViecId = value || null;
    }
    function clearCongViecId() {
        state.currentCongViecId = null;
    }
    function setRootId(value) {
        state.currentRootId = value || null;
    }
    function clearRootId() {
        state.currentRootId = null;
    }
    function isSameUser(a, b) {
        return String(a || '').trim().toLowerCase() === String(b || '').trim().toLowerCase();
    }
    function isCurrentUserTruongPhong() {
        return state.currentUser.isTruongPhong === true || state.currentUser.isCEO === true;
    }
    function serializeForm($form) {
        const arr = $form.serializeArray();
        const obj = {};
        $.each(arr, function (_, item) {
            if (Object.prototype.hasOwnProperty.call(obj, item.name)) {
                if (!Array.isArray(obj[item.name])) {
                    obj[item.name] = [obj[item.name]];
                }
                obj[item.name].push(item.value);
            } else {
                obj[item.name] = item.value;
            }
        });
        $form.find('input[type="checkbox"]').each(function () {
            const name = $(this).attr('name');
            if (!name) return;
            obj[name] = $(this).is(':checked');
        });
        return obj;
    }
    /* =========================
       AUTOSCROLL BOARD
       ========================= */
    function stopBoardAutoScroll() {
        autoScrollDragging = false;
        autoScrollViewId = null;
        if (autoScrollTimer) {
            cancelAnimationFrame(autoScrollTimer);
            autoScrollTimer = null;
        }
    }
    function ensureBoardAutoScroll(viewId) {
        if (autoScrollTimer) return;
        const wrap = getBoardWrap(viewId).find('[data-qcv-lanes]').get(0);
        if (!wrap) return;
        let last = 0;
        function tick(now) {
            if (!autoScrollDragging) { autoScrollTimer = null; return; }
            const rect = wrap.getBoundingClientRect();
            const dt = last ? Math.min(32, now - last) / 16.67 : 1; last = now;
            let delta = 0;
            if (autoScrollClientX && autoScrollClientX < rect.left + 70) delta = -18 * Math.min(1, (rect.left + 70 - autoScrollClientX) / 70);
            else if (autoScrollClientX > rect.right - 70) delta = 18 * Math.min(1, (autoScrollClientX - rect.right + 70) / 70);
            if (delta) wrap.scrollLeft += delta * dt;
            autoScrollTimer = requestAnimationFrame(tick);
        }
        autoScrollTimer = requestAnimationFrame(tick);
    }
    function updateBoardAutoScroll(viewId, clientX) {
        autoScrollViewId = viewId;
        autoScrollClientX = clientX || 0;
        autoScrollDragging = true;
        ensureBoardAutoScroll(viewId);
    }
    /* =========================
       USER FILTERS / PICKERS
       ========================= */
    function initUserFilter(selector, viewId) {
        const $input = $(selector);
        if (!$input.length) return;
        destroyKendoControl($input);
        $input.kendoDropDownList({
            optionLabel: '-- Tất cả --',
            filter: 'contains',
            dataTextField: 'text',
            dataValueField: 'value',
            autoBind: true,
            valuePrimitive: true,
            height: 420,
            dataSource: {
                transport: {
                    read: {
                        url: state.userDropdownUrl,
                        type: 'GET',
                        dataType: 'json'
                    }
                },
                schema: {
                    data: function (res) {
                        if (Array.isArray(res)) return res;
                        if (res && Array.isArray(res.data)) return res.data;
                        return [];
                    }
                }
            },
            change: function () {
                clearCongViecId();
                clearRootId();
                reloadBoard(viewId);
            }
        });
    }
    function initToolbarFilters(viewId) {
        initUserFilter('#ddlNguoiThucHien_' + viewId, viewId);
        initUserFilter('#ddlNguoiKiemTra_' + viewId, viewId);
        initUserFilter('#ddlAssignTo_' + viewId, viewId);
    }
    function initUserPicker(selector, selectedValue, popupContainer, options) {
        const $input = $(selector);
        if (!$input.length) return;
        const settings = $.extend(true, {
            placeholder: 'Chọn người dùng',
            url: state.userDropdownUrl,
            dataTextField: 'text',
            dataValueField: 'value',
            getReadData: null,
            filter: 'contains',
            suggest: true,
            minLength: 1,
            autoBind: true,
            clearButton: true,
            height: 420
        }, options || {});
        destroyKendoControl($input);
        const selected = selectedValue ?? $input.attr('data-selected') ?? '';
        $input.val('');
        $input.kendoComboBox({
            placeholder: settings.placeholder,
            filter: settings.filter,
            suggest: settings.suggest,
            minLength: settings.minLength,
            dataTextField: settings.dataTextField,
            dataValueField: settings.dataValueField,
            autoBind: settings.autoBind,
            valuePrimitive: true,
            height: settings.height,
            clearButton: settings.clearButton,
            popup: popupContainer ? { appendTo: popupContainer } : undefined,
            dataSource: {
                transport: {
                    read: {
                        url: settings.url,
                        type: 'GET',
                        dataType: 'json',
                        data: function () {
                            if (typeof settings.getReadData === 'function') {
                                return settings.getReadData() || {};
                            }
                            return {};
                        }
                    }
                },
                schema: {
                    data: function (res) {
                        if (Array.isArray(res)) return res;
                        if (res && Array.isArray(res.data)) return res.data;
                        return [];
                    }
                }
            },
            dataBound: function () {
                const combo = this;
                if (!selected) return;
                const data = combo.dataSource.view() || [];
                const textField = settings.dataTextField;
                const valueField = settings.dataValueField;
                const found = data.find(function (x) {
                    return String(x[valueField]).toLowerCase() === String(selected).toLowerCase();
                });
                if (found) {
                    combo.value(found[valueField]);
                    combo.text(found[textField]);
                    $input.val(found[valueField]);
                    $input.attr('data-selected', found[valueField]);
                } else {
                    combo.value('');
                    combo.text('');
                }
            },
            change: function () {
                const dataItem = this.dataItem();
                const val = this.value() || '';
                if (dataItem) {
                    this.text(dataItem[settings.dataTextField] || '');
                    $input.val(dataItem[settings.dataValueField] || '');
                    $input.attr('data-selected', dataItem[settings.dataValueField] || '');
                } else {
                    $input.val(val);
                    $input.attr('data-selected', val);
                }
            }
        });
    }
    function initUserPickerByDuAn(selector, selectedValue, popupContainer, url, placeholder, duAnIdOverride) {
        initUserPicker(selector, selectedValue, popupContainer, {
            placeholder: placeholder,
            url: url,
            dataTextField: 'Text',
            dataValueField: 'Value',
            filter: 'contains',
            suggest: true,
            minLength: 1,
            autoBind: true,
            clearButton: true,
            getReadData: function () {
                return {
                    duAnId: duAnIdOverride || getPopupDuAnId() || null
                };
            }
        });
    }
    function initUserDropDownByDuAn(selector, selectedValue, popupContainer, url, optionLabel, duAnIdOverride) {
        const $old = $(selector);
        if (!$old.length) return;
        const id = $old.attr('id');
        const name = $old.attr('name');
        const cls = $old.attr('class') || '';
        const selected = selectedValue ?? $old.attr('data-selected') ?? '';
        const $select = $('<select></select>', {
            id: id,
            name: name,
            class: cls,
            style: $old.attr('style') || 'width:100%;'
        });
        if ($old.attr('data-selected') != null) {
            $select.attr('data-selected', $old.attr('data-selected'));
        }
        $old.replaceWith($select);
        $select.kendoDropDownList({
            optionLabel: optionLabel || '-- Chọn --',
            filter: 'contains',
            height: 314,
            autoBind: true,
            valuePrimitive: true,
            dataTextField: 'Text',
            dataValueField: 'Value',
            popup: popupContainer ? { appendTo: popupContainer } : undefined,
            dataSource: {
                transport: {
                    read: {
                        url: url,
                        type: 'GET',
                        dataType: 'json',
                        data: function () {
                            return {
                                duAnId: duAnIdOverride || getPopupDuAnId() || null
                            };
                        }
                    }
                },
                schema: {
                    data: function (res) {
                        if (Array.isArray(res)) return res;
                        if (res && Array.isArray(res.data)) return res.data;
                        return [];
                    }
                }
            },
            dataBound: function () {
                if (selected) {
                    this.value(String(selected));
                }
            },
            change: function () {
                const val = this.value() || '';
                $select.attr('data-selected', val);
            }
        });
    }
    window.onDuAnChange_QcvPopup = function () {
        ['#qcvNguoiThucHienId', '#qcvNguoiKiemTraId', '#qcvAssignTo'].forEach(function (selector) {
            const combo = $(selector).data('kendoComboBox');
            if (!combo) return;
            combo.value('');
            combo.text('');
            $(selector).attr('data-selected', '').val('');
            combo.dataSource.read();
        });
    };
    window.gridDataFilter = function (viewId) {
        return {
            duAnId: getDuAnId(viewId) || null
        };
    };
    /* =========================
       TOOLBAR / FILTER EVENTS
       ========================= */
    function bindToolbarEvents(viewId) {
        $('#txtKeyword_' + viewId)
            .off('.qcvpro')
            .on('keydown.qcvpro', function (e) {
                if (e.key === 'Enter') {
                    e.preventDefault();
                    clearCongViecId();
                    clearRootId();
                    reloadBoard(viewId);
                }
            })
            .on('input.qcvpro', debounce(function () {
                clearCongViecId();
                clearRootId();
                reloadBoard(viewId);
            }, 400));
        $('#chkMain_' + viewId + ',#chkDetail_' + viewId + ',#chkOpen_' + viewId + ',#chkDone_' + viewId)
            .off('.qcvpro')
            .on('change.qcvpro', function () {
                clearCongViecId();
                clearRootId();
                reloadBoard(viewId);
            });
        $('#btnQcvOnlyNeedApprove_' + viewId)
            .off('.qcvpro')
            .on('click.qcvpro', function (e) {
                e.preventDefault();
                state.ui.onlyNeedApprove = !state.ui.onlyNeedApprove;
                $(this).toggleClass('active', state.ui.onlyNeedApprove);
                applyNeedApproveFilter(viewId);
            });
        $('#btnQcvClearRoot_' + viewId)
            .off('.qcvpro')
            .on('click.qcvpro', function (e) {
                e.preventDefault();
                clearRootId();
                reloadBoard(viewId);
            });
    }
    function getShowOpen(viewId) {
        return $('#chkOpen_' + viewId).is(':checked');
    }
    function getShowDone(viewId) {
        return $('#chkDone_' + viewId).is(':checked');
    }
    function filterByCongViecCha(congViecId, viewId) {
        setCongViecId(congViecId);
        reloadBoard(viewId || state.currentViewId);
    }
    function clearCongViecFilter(viewId) {
        clearCongViecId();
        reloadBoard(viewId || state.currentViewId);
    }
    let loadingProgressTimer = null;

    function setLoadingProgress(viewId, value, visible) {
        const $box = $('#qcvLoad_' + viewId);
        if (!$box.length) return;
        const percent = Math.max(0, Math.min(100, Math.round(value || 0)));
        $('#qcvLoadBar_' + viewId).css('width', percent + '%');
        $('#qcvLoadText_' + viewId).text(percent + '%');
        $box.toggleClass('d-none', visible === false).attr('aria-hidden', visible === false ? 'true' : 'false');
    }

    function startLoadingProgress(viewId) {
        if (loadingProgressTimer) window.clearInterval(loadingProgressTimer);
        let value = 7;
        setLoadingProgress(viewId, value, true);
        loadingProgressTimer = window.setInterval(function () {
            value = Math.min(92, value + (value < 55 ? 9 : value < 80 ? 5 : 2));
            setLoadingProgress(viewId, value, true);
            if (value >= 92) window.clearInterval(loadingProgressTimer);
        }, 120);
    }

    function finishLoadingProgress(viewId) {
        if (loadingProgressTimer) window.clearInterval(loadingProgressTimer);
        loadingProgressTimer = null;
        setLoadingProgress(viewId, 100, true);
        window.setTimeout(function () { setLoadingProgress(viewId, 100, false); }, 220);
    }

    function parseBoardDate(value) {
        if (!value) return null;
        const date = new Date(value + 'T00:00:00');
        return isNaN(date.getTime()) ? null : date;
    }

    function isDueSoonCard($card) {
        const due = parseBoardDate($card.attr('data-duedate'));
        if (!due) return false;
        const now = new Date();
        now.setHours(0, 0, 0, 0);
        const max = new Date(now);
        max.setDate(max.getDate() + 7);
        return due >= now && due <= max && String($card.attr('data-status')) !== '6';
    }

    function applyDashboardFilter(viewId) {
        const filter = state.ui.dashboardFilter || 'all';
        const $wrap = getBoardWrap(viewId);
        const $cards = $wrap.find('.qcv-card');
        $cards.each(function () {
            const $card = $(this);
            let show = true;
            if (filter === 'overdue') show = $card.hasClass('is-overdue');
            else if (filter === 'dueSoon') show = isDueSoonCard($card);
            else if (filter === 'approve') show = toBool($card.attr('data-needapprove'));
            const selected = getViewRoot(viewId).data('peopleFilter');
            if (selected) {
                const meta = peopleMeta($card);
                show = show && (selected.department === null || meta.department === selected.department) && (selected.manager === null || meta.manager === selected.manager);
            }
            show = show && qvHop(viewId, $card);
            $card.toggleClass('d-none', !show).toggleClass('qcv-dashboard-hidden', !show);
        });
        $wrap.find('.qcv-col').each(function () {
            const $col = $(this);
            if ($col.hasClass('qv-col')) return;
            let $empty = $col.find('.qcv-empty-filter');
            if (!$empty.length) $empty = $('<div class="qcv-empty-filter">Không có công việc phù hợp</div>').appendTo($col.find('.qcv-col-body').first());
            $col.toggleClass('qcv-col-filter-empty', filter !== 'all' && $col.find('.qcv-card:not(.qcv-dashboard-hidden)').length === 0);
        });
        $('#' + viewId).find('[data-qcv-filter]').removeClass('active').attr('aria-pressed', 'false').filter('[data-qcv-filter="' + filter + '"]').addClass('active').attr('aria-pressed', 'true');
        qvVe(viewId);
    }

    function buildManagerDashboard(viewId, managerProjects) {
        const $list = $('#' + viewId).find('[data-qcv-managers]');
        if (!$list.length) return;
        const rows = Object.keys(managerProjects).map(function (name) { return { name: name, count: managerProjects[name].size }; }).sort(function (a, b) { return b.count - a.count || a.name.localeCompare(b.name); }).slice(0, 6);
        if (!rows.length) { $list.html('<div class="small text-muted">Chưa có dữ liệu</div>'); return; }
        $list.html(rows.map(function (x) {
            const initials = x.name.split(/\s+/).filter(Boolean).slice(-2).map(function (p) { return p.charAt(0).toUpperCase(); }).join('');
            return '<div class="list-group-item d-flex align-items-center px-0"><span class="badge badge-primary img-size-32 rounded-circle d-inline-flex align-items-center justify-content-center mr-2">' + htmlEncode(initials || 'NV') + '</span><span class="text-truncate flex-grow-1" title="' + htmlEncode(x.name) + '">' + htmlEncode(x.name) + '</span><span class="badge badge-light ml-2">' + x.count + ' DA</span></div>';
        }).join(''));
    }

    function updateDashboard(viewId) {
        const $page = $('#' + viewId);
        const $cards = getBoardWrap(viewId).find('.qcv-card').filter(function () { return qvHop(viewId, $(this)); });
        const projects = new Set();
        const projectsDueSoon = new Set();
        const managerProjects = {};
        let overdue = 0, dueSoon = 0, approve = 0;
        $cards.each(function () {
            const $card = $(this);
            const projectId = String($card.attr('data-duanid') || $card.attr('data-project') || '').trim();
            const manager = String($card.attr('data-manager') || '').trim();
            if (projectId) projects.add(projectId);
            if ($card.hasClass('is-overdue')) overdue++;
            if (isDueSoonCard($card)) { dueSoon++; if (projectId) projectsDueSoon.add(projectId); }
            if (toBool($card.attr('data-needapprove'))) approve++;
            if (manager && projectId) {
                if (!managerProjects[manager]) managerProjects[manager] = new Set();
                managerProjects[manager].add(projectId);
            }
        });
        $page.find('[data-qcv-kpi="total"]').text($cards.length);
        $page.find('[data-qcv-kpi="overdue"]').text(overdue);
        $page.find('[data-qcv-kpi="dueSoon"]').text(dueSoon);
        $page.find('[data-qcv-kpi="approve"]').text(approve);
        $page.find('[data-qcv-kpi="projects"]').text(projects.size);
        $page.find('[data-qcv-kpi="projectsDueSoon"]').text(projectsDueSoon.size);
        buildManagerDashboard(viewId, managerProjects);
        buildPeopleTree(viewId);
        applyDashboardFilter(viewId);
    }

    function bindDashboardEvents(viewId) {
        const $page = $('#' + viewId);
        $page.off('click.qcvkpi', '[data-qcv-filter]').on('click.qcvkpi', '[data-qcv-filter]', function () {
            state.ui.dashboardFilter = $(this).attr('data-qcv-filter') || 'all';
            applyDashboardFilter(viewId);
        });
    }

    /* =========================
       BOARD RELOAD
       ========================= */
    /* 02/12/2026 — «Xem thêm»: nạp thêm 50 thẻ mỗi cột, giữ vị trí cuộn của cột vừa bấm */
    $(document).off('click.qvthem').on('click.qvthem', '[data-qv-them]', function (e) {
        e.preventDefault(); e.stopPropagation();
        var wid = ($(this).closest('[id^="qcvBoardWrap_"]').attr('id') || '').replace('qcvBoardWrap_', '');
        var viewId = wid || state.currentViewId;
        state.soThe = state.soThe || {};
        state.soThe[viewId] = ((state.soThe[viewId] || 50) + 50);
        $(this).prop('disabled', true).html('<i class="fas fa-spinner fa-spin" aria-hidden="true"></i>Đang nạp…');
        reloadBoard(viewId);
    });
    function reloadBoard(viewId) {
        stopBoardAutoScroll();
        viewId = viewId || state.currentViewId;
        if (!viewId) return;
        const wrap = getBoardWrap(viewId);
        if (!wrap.length) return;
        startLoadingProgress(viewId);
        const requestVersion = ++boardRequestVersion;
        if (boardRequest && boardRequest.readyState !== 4) boardRequest.abort();
        wrap.attr('aria-busy', 'true');
        boardRequest = $.ajax({
            url: state.currentBoardUrl,
            type: 'GET',
            data: {
                duAnId: getDuAnId(viewId) || null,
                keyword: getKeyword(viewId) || null,
                nguoiThucHienId: getNguoiThucHienId(viewId) || null,
                nguoiKiemTraId: getNguoiKiemTraId(viewId) || null,
                assignTo: getAssignTo(viewId) || null,
                congViecId: state.currentCongViecId || null,
                loaiHienThi: getLoaiHienThi(viewId),
                anHoanThanh: getAnHoanThanh(viewId),
                showOpen: getShowOpen(viewId),
                showDone: getShowDone(viewId),
                nam: getNam(viewId) || null,
                take: (state.soThe && state.soThe[viewId]) || 50,   /* 02/12/2026: 50 thẻ/cột, «Xem thêm» +50 */
                currentUserName: state.currentUser.userName || null
            },
            success: function (html) {
                if (requestVersion !== boardRequestVersion || !document.getElementById(viewId)) return;
                if (window.kendo) kendo.destroy(wrap);
                wrap.html(html);
                if (qvCo(viewId)) qvSauTai(viewId); else prepareCompactBoard(viewId);
                initBoardEvents(viewId);
                if (!qvCo(viewId)) initBoardUX(viewId);
                bindActionButtons(viewId);
                if (dragEnabled) initSortable(viewId);
                bindLightweightCardEvents(viewId);
                applyNeedApproveFilter(viewId);
                if (state.currentRootId && !qvCo(viewId)) applyRootFocus(viewId, state.currentRootId);
                updateDashboard(viewId);
                finishLoadingProgress(viewId);
            },
            error: function (xhr) {
                if (xhr.statusText === 'abort' || requestVersion !== boardRequestVersion) return;
                finishLoadingProgress(viewId);
                // 04/12/2026: máy chủ trả trang lỗi HTML → trước in NGUYÊN mã HTML ra màn; nay chỉ lấy phần chữ đọc được (DOMParser không chạy script), tối đa 300 ký tự
                var loiTxt = (xhr && xhr.responseText) || '';
                if (/<\w+[^>]*>/.test(loiTxt)) { try { loiTxt = (new DOMParser().parseFromString(loiTxt, 'text/html').body.textContent || ''); } catch (e) { loiTxt = ''; } }
                loiTxt = loiTxt.replace(/\s+/g, ' ').trim().slice(0, 300) || 'Vui lòng thử lại';
                wrap.html('<div class="qcv-empty-state"><div><div class="qcv-empty-title">Không tải được dữ liệu</div><div class="qcv-empty-text">' + htmlEncode(loiTxt) + '</div></div></div>');
                updateDashboard(viewId);
            },
            complete: function () {
                if (requestVersion === boardRequestVersion) wrap.attr('aria-busy', 'false');
            }
        });
    }
    /* =========================
       COPY / EXPAND
       ========================= */
    function bindCopyTextEvents() {
        $(document)
            .off('mousedown.qcvcopy touchstart.qcvcopy pointerdown.qcvcopy', '.card-copy')
            .on('mousedown.qcvcopy touchstart.qcvcopy pointerdown.qcvcopy', '.card-copy', function (e) {
                e.stopPropagation();
            });
        $(document)
            .off('dragstart.qcvcopy', '.card-copy')
            .on('dragstart.qcvcopy', '.card-copy', function (e) {
                e.stopPropagation();
                return false;
            });
    }
    function initExpandableText(container) {
        const $root = container ? $(container) : $(document);
        $root.find('.qcv-expandable').each(function () {
            const $wrap = $(this);
            const $content = $wrap.find('.qcv-expandable-content').first();
            const $btn = $wrap.find('.qcv-expandable-toggle').first();
            if (!$content.length || !$btn.length) return;
            $wrap.removeClass('is-expanded');
            $btn.text('... Xem thêm');
            const el = $content.get(0);
            if (!el) return;
            const needExpand = el.scrollHeight > el.clientHeight + 2;
            $btn.prop('hidden', !needExpand);
        });
        $root.find('.qcv-expandable-toggle')
            .off('click.qcvexpand')
            .on('click.qcvexpand', function (e) {
                e.preventDefault();
                e.stopPropagation();
                const $btn = $(this);
                const $wrap = $btn.closest('.qcv-expandable');
                const expanded = $wrap.hasClass('is-expanded');
                if (expanded) {
                    $wrap.removeClass('is-expanded');
                    $btn.text('... Xem thêm');
                } else {
                    $wrap.addClass('is-expanded');
                    $btn.text('Thu gọn');
                }
            });
    }
    function initAutoSelectCopy(container) {
        const $root = container ? $(container) : $(document);
        $root.find('.card-copy')
            .off('dblclick.qcvcopy')
            .on('dblclick.qcvcopy', function (e) {
                e.preventDefault();
                e.stopPropagation();
                const $el = $(this);
                $('.card-copy').removeClass('selected');
                $el.addClass('selected');
                const range = document.createRange();
                range.selectNodeContents(this);
                const selection = window.getSelection();
                if (!selection) return;
                selection.removeAllRanges();
                selection.addRange(range);
            });
        $(document)
            .off('click.qcvcopyclear')
            .on('click.qcvcopyclear', function (e) {
                if ($(e.target).closest('.card-copy').length) return;
                const selection = window.getSelection();
                if (selection) {
                    selection.removeAllRanges();
                }
                $('.card-copy').removeClass('selected');
            });
    }
    /* =========================
       BOARD UX / ROOT HIGHLIGHT
       ========================= */
    function getCardMeta($card) {
        return {
            id: $card.data('id') || null,
            rootId: $card.data('root') || $card.data('rootid') || null,
            parentCardId: $card.data('parent') || $card.data('parentid') || null,
            chiTietId: $card.data('chitietid') || null,
            loiId: $card.data('loiid') || null,
            duAnId: $card.data('duanid') || null,
            itemType: normalizeItemType($card.data('itemtype')),
            currentStatus: Number(
                $card.data('status') ||
                $card.data('statusid') ||
                $card.data('kanbantrangthaiid') ||
                0
            ),
            trangThaiId: Number($card.data('trangthaiid') || 0),
            nguoiThucHienId: String($card.data('nguoithuchienid') || ''),
            nguoiKiemTraId: String($card.data('nguoikiemtraid') || ''),
            nguoiXuLyLoiId: String($card.data('nguoixulyloiid') || ''),
            assignTo: String($card.data('assignto') || ''),
            needApprove: toBool($card.data('needapprove')),
            canDrag: toBool($card.data('candrag')),
            allowedNextKanban: String($card.data('allowednextkanban') || '')
        };
    }
    function highlightRelatedCards(viewId, rootId) {
        const $root = getViewRoot(viewId);
        if (!$root.length) return;
        $root.find('.qcv-card').removeClass('qcv-root-highlight qcv-root-dim');
        if (!rootId) return;
        $root.find(`.qcv-card[data-root="${rootId}"]`).addClass('qcv-root-highlight');
    }
    function clearHighlightRelatedCards(viewId) {
        const $root = getViewRoot(viewId);
        if (!$root.length) return;
        $root.find('.qcv-card').removeClass('qcv-root-highlight qcv-root-dim');
    }
    function applyRootFocus(viewId, rootId) {
        const $root = getViewRoot(viewId);
        if (!$root.length) return;
        if (!rootId) {
            $root.find('.qcv-card').show();
            $root.find('.qcv-group-separator').show();
            return;
        }
        $root.find('.qcv-card').each(function () {
            const sameRoot = String($(this).data('root') || '') === String(rootId);
            $(this).toggle(sameRoot);
        });
        $root.find('.qcv-group-separator').each(function () {
            const $nextCards = $(this).nextUntil('.qcv-group-separator', '.qcv-card:visible');
            $(this).toggle($nextCards.length > 0);
        });
    }
    function applyNeedApproveFilter(viewId) {
        const $root = getViewRoot(viewId);
        if (!$root.length) return;
        if (!state.ui.onlyNeedApprove) {
            if (state.currentRootId) {
                applyRootFocus(viewId, state.currentRootId);
            } else {
                $root.find('.qcv-card').show();
                $root.find('.qcv-group-separator').show();
            }
            return;
        }
        $root.find('.qcv-card').each(function () {
            const needApprove = toBool($(this).data('needapprove')) || $(this).hasClass('need-approve');
            const sameRoot = !state.currentRootId || String($(this).data('root') || '') === String(state.currentRootId);
            $(this).toggle(needApprove && sameRoot);
        });
        $root.find('.qcv-group-separator').each(function () {
            const $nextCards = $(this).nextUntil('.qcv-group-separator', '.qcv-card:visible');
            $(this).toggle($nextCards.length > 0);
        });
    }
    function initBoardUX(viewId) {
        const root = getViewRoot(viewId);
        if (!root.length || root.data('qcvUxBound')) return;
        root.data('qcvUxBound', true);
        root.on('click.qcvroot', '.qcv-card', function (e) {
            if ($(e.target).closest('.qcv-card-actions,.btn,button,a,input,textarea,select,label').length) return;
            const rootId = this.getAttribute('data-root');
            setRootId(rootId || null);
            highlightRelatedCards(viewId, rootId);
        });
        root.on('click.qcvroot', '.qcv-group-separator', function () {
            const $firstCard = $(this).nextUntil('.qcv-group-separator', '.qcv-card').first();
            const rootId = $firstCard.attr('data-root');
            setRootId(rootId || null);
            applyRootFocus(viewId, rootId);
            applyNeedApproveFilter(viewId);
        });
    }
    /* =========================
       LOCAL RULE / DRAG RULE
       ========================= */
    function parseAllowedNextKanban(str) {
        return String(str || '')
            .split(',')
            .map(function (x) { return Number(String(x).trim()); })
            .filter(function (x) { return !!x; });
    }
    function localFallbackCanMove(meta, targetStatus) {
        const currentUserId = String(state.currentUser.userId || '');
        const isTruongPhong = isCurrentUserTruongPhong();
        const isNguoiThucHien = meta.nguoiThucHienId && currentUserId && isSameUser(meta.nguoiThucHienId, currentUserId);
        const isNguoiKiemTra = meta.nguoiKiemTraId && currentUserId && isSameUser(meta.nguoiKiemTraId, currentUserId);
        const isNguoiXuLyLoi = meta.nguoiXuLyLoiId && currentUserId && isSameUser(meta.nguoiXuLyLoiId, currentUserId);
        if (!targetStatus || targetStatus < 1 || targetStatus > 6) {
            return { ok: false, message: 'Cột đích không hợp lệ.' };
        }
        if (meta.currentStatus === targetStatus) {
            return { ok: false, message: 'Trạng thái không thay đổi.' };
        }
        if (isMainType(meta.itemType) || isDetailType(meta.itemType)) {
            if (meta.currentStatus === 1 && targetStatus === 2) {
                return isTruongPhong
                    ? { ok: true }
                    : { ok: false, message: 'Chỉ Trưởng phòng được chuyển Mới -> Đã giao.' };
            }
            if (meta.currentStatus === 2 && targetStatus === 3) {
                return (isTruongPhong || isNguoiThucHien)
                    ? { ok: true }
                    : { ok: false, message: 'Chỉ Trưởng phòng hoặc Người thực hiện được chuyển Đã giao -> Đang làm.' };
            }
            if (meta.currentStatus === 3 && targetStatus === 4) {
                return (isNguoiThucHien || isTruongPhong)
                    ? { ok: true, requireChecker: true }
                    : { ok: false, message: 'Chỉ Người thực hiện hoặc Trưởng phòng được chuyển Đang làm -> Test.' };
            }
            if (meta.currentStatus === 3 && targetStatus === 6) {
                return isTruongPhong
                    ? { ok: true }
                    : { ok: false, message: 'Chỉ Trưởng phòng được chuyển Đang làm -> Hoàn thành.' };
            }
            if (meta.currentStatus === 4 && targetStatus === 6) {
                return (isNguoiKiemTra || isTruongPhong)
                    ? { ok: true }
                    : { ok: false, message: 'Chỉ Người kiểm tra hoặc Trưởng phòng được chuyển Test -> Hoàn thành.' };
            }
            if (meta.currentStatus === 4 && targetStatus === 5) {
                return (isNguoiKiemTra || isTruongPhong)
                    ? { ok: true, requireFixer: true }
                    : { ok: false, message: 'Chỉ Người kiểm tra hoặc Trưởng phòng được chuyển Test -> Sửa lỗi.' };
            }
            if (meta.currentStatus === 5 && targetStatus === 4) {
                return (isNguoiXuLyLoi || isNguoiThucHien || isTruongPhong)
                    ? { ok: true, requireChecker: true }
                    : { ok: false, message: 'Chỉ Người sửa lỗi, Người thực hiện hoặc Trưởng phòng được chuyển Sửa lỗi -> Test.' };
            }
            if (meta.currentStatus === 5 && targetStatus === 3) {
                return (isNguoiXuLyLoi || isNguoiThucHien || isTruongPhong)
                    ? { ok: true }
                    : { ok: false, message: 'Không có quyền chuyển Sửa lỗi -> Đang làm.' };
            }
            return { ok: false, message: 'Luồng chuyển trạng thái chưa được cho phép.' };
        }
        if (isTestType(meta.itemType)) {
            if (meta.currentStatus === 4 && targetStatus === 5) {
                return (isNguoiKiemTra || isTruongPhong)
                    ? { ok: true, requireFixer: true }
                    : { ok: false, message: 'Chỉ Tester hoặc Trưởng phòng được kéo Test -> Sửa lỗi.' };
            }
            if (meta.currentStatus === 4 && targetStatus === 6) {
                return (isNguoiKiemTra || isTruongPhong)
                    ? { ok: true }
                    : { ok: false, message: 'Chỉ Tester hoặc Trưởng phòng được kéo Test -> Hoàn thành.' };
            }
            return { ok: false, message: 'Card Test chỉ được chuyển sang Sửa lỗi hoặc Hoàn thành.' };
        }
        if (isFixType(meta.itemType)) {
            if (meta.currentStatus === 5 && targetStatus === 4) {
                return (isNguoiXuLyLoi || isTruongPhong)
                    ? { ok: true, requireChecker: true }
                    : { ok: false, message: 'Chỉ Người sửa lỗi hoặc Trưởng phòng được kéo Sửa lỗi -> Test.' };
            }
            if (meta.currentStatus === 5 && targetStatus === 3) {
                return (isNguoiXuLyLoi || isTruongPhong)
                    ? { ok: true }
                    : { ok: false, message: 'Chỉ Người sửa lỗi hoặc Trưởng phòng được kéo Sửa lỗi -> Đang làm.' };
            }
            return { ok: false, message: 'Card Sửa lỗi chỉ được chuyển về Đang làm hoặc Test.' };
        }
        return { ok: false, message: 'Không xác định được loại card để xử lý kéo thả.' };
    }
    function canMove($card, targetStatus) {
        const meta = getCardMeta($card);
        if (meta.currentStatus === targetStatus) {
            return { ok: false, message: 'Trạng thái không thay đổi.' };
        }
        if (meta.canDrag === false) {
            return { ok: false, message: 'Bạn không có quyền kéo card này.' };
        }
        const allowed = parseAllowedNextKanban(meta.allowedNextKanban);
        if (allowed.length > 0) {
            if (allowed.indexOf(Number(targetStatus)) < 0) {
                return { ok: false, message: 'Không được phép chuyển sang cột này.' };
            }
            if ((Number(targetStatus) === 4) && !meta.nguoiKiemTraId) {
                return { ok: true, requireChecker: true };
            }
            if ((Number(targetStatus) === 5) && !meta.nguoiXuLyLoiId) {
                return { ok: true, requireFixer: true };
            }
            return { ok: true };
        }
        return localFallbackCanMove(meta, targetStatus);
    }
    /* =========================
       MOVE STATUS
       ========================= */
    function moveStatus(id, trangThaiId, assignTo, viewId, itemType, chiTietId, mode, loiId) {
        const type = normalizeItemType(itemType);
        const isDetail = isDetailType(type);
        const isLoi = isTestType(type) || isFixType(type);
        let url = '';
        let postData = {};
        if (isLoi) {
            url = getControllerUrl() + '/MoveStatusLoi';
            postData = {
                loiId: loiId,
                congViecId: id,
                chiTietCongViecId: chiTietId,
                trangThaiId: trangThaiId,
                assignTo: assignTo,
                mode: mode || null,
                itemType: type
            };
        } else if (isDetail) {
            url = getControllerUrl() + '/MoveStatusDetail';
            postData = {
                id: chiTietId,
                congViecId: id,
                trangThaiId: trangThaiId,
                assignTo: assignTo,
                mode: mode || null,
                itemType: type
            };
        } else {
            url = getControllerUrl() + '/MoveStatus';
            postData = {
                id: id,
                trangThaiId: trangThaiId,
                assignTo: assignTo,
                mode: mode || null,
                itemType: type
            };
        }
        $.post(url, postData)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Cập nhật trạng thái thành công.'));
                } else {
                    notifyError(getResponseMessage(rs, 'Không cập nhật được trạng thái.'));
                }
                reloadBoard(viewId || state.currentViewId);
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Không cập nhật được trạng thái.');
                reloadBoard(viewId || state.currentViewId);
            });
    }
    /* =========================
       WINDOW / POPUP
       ========================= */
    function closePopup() {
        if (state.currentPopup && typeof state.currentPopup.close === 'function') {
            state.currentPopup.close();
            return;
        }
        const $lastWindow = $('.k-window-content:visible').last();
        if ($lastWindow.length) {
            const win = $lastWindow.data('kendoWindow');
            if (win) {
                win.close();
            }
        }
    }
    function closePopupByElement(element) {
        const $windowContent = $(element).closest('.k-window-content');
        if (!$windowContent.length) {
            closePopup();
            return;
        }
        const win = $windowContent.data('kendoWindow');
        if (win) {
            win.close();
            return;
        }
        closePopup();
    }
    function openWindow(title, url, width, height, onRefreshDone) {
        closePopup();
        const popupId = 'qcv_popup_' + Date.now();
        const $el = $('<div id="' + popupId + '"></div>').appendTo('body');
        $el.kendoWindow({
            title: title || 'Chi tiết',
            modal: true,
            visible: false,
            resizable: true,
            draggable: true,
            width: window.innerWidth < 768 ? '100%' : width || '960px',
            height: window.innerWidth < 768 ? window.innerHeight + 'px' : height || 'auto',
            actions: window.innerWidth < 768 ? ['Close'] : ['Maximize', 'Close'],
            refresh: function () {
                if (typeof onRefreshDone === 'function') {
                    onRefreshDone();
                }
                this.center();
            },
            open: function () {
                this.center();
            },
            activate: function () {
                this.center();
            },
            deactivate: function () {
                const win = $(this.element).data('kendoWindow');
                if (win) win.destroy();
                $(this.element).remove();
                state.currentPopup = null;
            }
        });
        state.currentPopup = $el.data('kendoWindow');
        state.currentPopup.refresh({ url: url, cache: false });
        state.currentPopup.center().open();
    }
    function openWindowWithContent(title, html, width, height, onInit) {
        closePopup();
        const popupId = 'qcv_popup_' + Date.now();
        const $el = $('<div id="' + popupId + '"></div>').appendTo('body');
        $el.kendoWindow({
            title: title || 'Chi tiết',
            modal: true,
            visible: false,
            resizable: true,
            draggable: true,
            width: window.innerWidth < 768 ? '100%' : width || '680px',
            height: height || 'auto',
            actions: ['Close'],
            open: function () {
                if (typeof onInit === 'function') {
                    onInit();
                }
                this.center();
            },
            activate: function () {
                this.center();
            },
            deactivate: function () {
                const win = $(this.element).data('kendoWindow');
                if (win) win.destroy();
                $(this.element).remove();
                state.currentPopup = null;
            }
        });
        state.currentPopup = $el.data('kendoWindow');
        state.currentPopup.content(html);
        state.currentPopup.center().open();
    }
    /* =========================
       SORTABLE
       ========================= */
    function initSortable(viewId) {
        const root = getViewRoot(viewId);
        root.find('.qcv-sortable').each(function () {
            const old = $(this).data('kendoSortable');
            if (old) old.destroy();
        });
        root.find('.qcv-sortable').kendoSortable({
            handler: '[data-qcv-drag-handle]',
            filter: '.qcv-card:not(.no-drag)',
            cursor: 'grabbing',
            connectWith: '#' + viewId + ' .qcv-sortable',
            autoScroll: false,
            hint: function (element) {
                return element
                    .clone()
                    .attr('data-qcv-drag-preview', '').removeAttr('id');
            },
            placeholder: function (element) {
                return $('<div class="border rounded bg-light mb-2" aria-hidden="true"></div>').height(element.outerHeight());
            },
            start: function (e) {
                const $item = $(e.item);
                const $root = getViewRoot(viewId);
                const meta = getCardMeta($item);
                if (meta.canDrag === false) {
                    e.preventDefault();
                    notifyWarning('Bạn không có quyền kéo card này.');
                    return;
                }
                $item.addClass('qcv-is-dragging-source');
                $root.addClass('qcv-board-is-dragging').attr('data-qcv-dragging', 'true');
                $root.find('.qcv-col-body,.qcv-column-body').addClass('qcv-dropzone-ready');
                updateBoardAutoScroll(viewId, 0);
            },
            move: function (e) {
                const $targetContainer = $(e.target).closest('.qcv-sortable');
                root.find('.qcv-col-body,.qcv-column-body').removeClass('qcv-dropzone-hover');
                if ($targetContainer.length) {
                    $targetContainer.addClass('qcv-dropzone-hover');
                }
                const originalEvent = e.originalEvent || e.event || window.event;
                const clientX =
                    (originalEvent && typeof originalEvent.clientX === 'number') ? originalEvent.clientX :
                        (originalEvent && originalEvent.originalEvent && typeof originalEvent.originalEvent.clientX === 'number') ? originalEvent.originalEvent.clientX :
                            0;
                updateBoardAutoScroll(viewId, clientX);
            },
            end: function (e) {
                const $item = $(e.item);
                const $root = getViewRoot(viewId);
                $item.removeClass('qcv-is-dragging-source');
                $root.removeClass('qcv-board-is-dragging').removeAttr('data-qcv-dragging');
                $root.find('.qcv-col-body,.qcv-column-body').removeClass('qcv-dropzone-ready qcv-dropzone-hover');
                stopBoardAutoScroll();
            },
            change: function (e) {
                const $card = $(e.item);
                const $targetContainer = $card.closest('.qcv-sortable');
                const targetStatus = Number($targetContainer.data('statusid') || $targetContainer.data('status') || 0);
                const meta = getCardMeta($card);
                const rule = canMove($card, targetStatus);
                if (!rule.ok) {
                    notifyWarning(rule.message || 'Không được phép chuyển trạng thái.');
                    reloadBoard(viewId);
                    return;
                }
                if (rule.requireChecker) {
                    openPopupChuyenNguoi(meta.id, targetStatus, 'checker', meta.itemType, meta.chiTietId, meta.loiId, meta.duAnId);
                    return;
                }
                if (rule.requireFixer) {
                    openPopupChuyenNguoi(meta.id, targetStatus, 'fixer', meta.itemType, meta.chiTietId, meta.loiId, meta.duAnId);
                    return;
                }
                moveStatus(meta.id, targetStatus, null, viewId, meta.itemType, meta.chiTietId, null, meta.loiId);
            }
        });
    }
    /* =========================
       POPUP CHUYỂN NGƯỜI
       ========================= */
    function openPopupChuyenNguoi(id, nextTrangThaiId, mode, itemType, chiTietId, loiId, duAnId) {
        if (!id) {
            notifyWarning('Không tìm thấy công việc.');
            return;
        }
        const title = mode === 'checker' ? 'Chọn người kiểm tra' : 'Chọn người sửa lỗi';
        const query = $.param({
            id: id || '',
            nextTrangThaiId: nextTrangThaiId || '',
            mode: mode || '',
            itemType: itemType || '',
            chiTietId: chiTietId || '',
            loiId: loiId || '',
            duAnId: duAnId || ''
        });
        openWindow(
            title,
            getControllerUrl() + '/PopupChuyenNguoi?' + query,
            '620px',
            'auto',
            function () {
                initChuyenNguoiPopup();
            }
        );
    }
    function onCloseChuyenNguoiPopup() {
        const $form = $('#frmQcvChuyenNguoi');
        if (!$form.length) return;
        const submitted = $form.data('submitted') === true;
        if (!submitted) {
            reloadBoard(state.currentViewId);
        }
    }
    function initChuyenNguoiPopup() {
        const $form = $('#frmQcvChuyenNguoi');
        if (!$form.length) return;
        const $popup = $form.closest('.k-window-content');
        const mode = ($form.find('input[name="Mode"]').val() || '').toLowerCase();
        const duAnId = $form.find('input[name="DuAnId"]').val() || $form.attr('data-duanid') || null;
        $form.data('submitted', false);
        initUserDropDownByDuAn(
            '#frmQcvChuyenNguoi input[name="AssignTo"]',
            $('#frmQcvChuyenNguoi input[name="AssignTo"]').attr('data-selected') ||
            $('#frmQcvChuyenNguoi input[name="AssignTo"]').val(),
            $popup,
            mode === 'checker'
                ? '/TaiKhoan/GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn'
                : '/TaiKhoan/GetTaiKhoanNguoiThucHienTaoMoiFromDuAn',
            mode === 'checker' ? 'Chọn người kiểm tra' : 'Chọn người sửa lỗi',
            duAnId
        );
        const win = $popup.data('kendoWindow');
        if (win) {
            win.unbind('close', onCloseChuyenNguoiPopup);
            win.bind('close', onCloseChuyenNguoiPopup);
        }
        $('#frmQcvChuyenNguoi .js-qcv-confirm-move')
            .off('click.qcv')
            .on('click.qcv', function (e) {
                e.preventDefault();
                e.stopPropagation();
                saveChuyenNguoiPopup();
            });
        $('#frmQcvChuyenNguoi .js-qcv-close-popup')
            .off('click.qcv')
            .on('click.qcv', function (e) {
                e.preventDefault();
                e.stopPropagation();
                closePopupByElement(this);
                reloadBoard(state.currentViewId);
            });
    }
    function saveChuyenNguoiPopup() {
        const $form = $('#frmQcvChuyenNguoi');
        if (!$form.length) return;
        const data = serializeForm($form);
        const ddl = $('#frmQcvChuyenNguoi [name="AssignTo"]').data('kendoDropDownList');
        if (ddl) {
            data.AssignTo = ddl.value();
        }
        if (!data.AssignTo) {
            notifyWarning('Vui lòng chọn người phù hợp.');
            return;
        }
        $form.data('submitted', true);
        closePopupByElement($form[0]);
        moveStatus(
            data.Id,
            data.NextTrangThaiId,
            data.AssignTo,
            state.currentViewId,
            data.ItemType,
            data.ChiTietId,
            data.Mode,
            data.LoiId
        );
    }
    /* =========================
       VIEW BUTTON ACTIONS
       ========================= */
    function initBoardEvents(viewId) {
        const root = getViewRoot(viewId);
        if (!root.length || root.data('qcvBoardEventsBound')) return;
        root.data('qcvBoardEventsBound', true);
        root.on('click.qcvboard', '.qcv-card-more-btn', function (e) {
            e.preventDefault();
            e.stopPropagation();
            const btn = $(this);
            const card = btn.closest('.qcv-card');
            const extra = card.find('.qcv-card-extra').first();
            const expanded = btn.attr('aria-expanded') === 'true';
            btn.attr('aria-expanded', (!expanded).toString());
            btn.find('span').text(expanded ? 'Chi tiết' : 'Thu gọn');
            btn.find('i').toggleClass('fa-chevron-down', expanded).toggleClass('fa-chevron-up', !expanded);
            extra.prop('hidden', expanded);
            card.find('[data-qcv-secondary]').toggleClass('d-none', expanded);
        });
        root.on('click.qcvboard', '.js-qcv-card-edit, .js-qcv-card-open-detail, .js-qcv-card-open-loi', function (e) {
            e.preventDefault();
            e.stopPropagation();
            const $target = $(this);
            if ($target.hasClass('js-qcv-card-edit')) {
                openPopupCongViecEdit($target.data('id'));
                return;
            }
            if ($target.hasClass('js-qcv-card-open-detail')) {
                openPopupChiTiet($target.data('id'));
                return;
            }
            openPopupLoi($target.data('id'), $target.data('chitietid'));
        });
    }
    function bindActionButtons(viewId) {
        const resolvedViewId = viewId || state.currentViewId;
        const root = getViewRoot(resolvedViewId);
        if (!root.length || root.data('qcvActionBound')) return;
        root.data('qcvActionBound', true);
        root.on('click.qcvaction', '.qcv-card-actions [data-action], .qcv-action-group [data-action]', function (e) {
            e.preventDefault();
            e.stopPropagation();
            const $btn = $(this);
            const action = String($btn.data('action') || '').toLowerCase();
            const id = $btn.data('id');
            const parentId = $btn.data('parent-id');
            switch (action) {
                case 'edit-main': SuaViecChinh(id); break;
                case 'edit-detail': SuaViecChiTiet(id); break;
                case 'add-detail': openPopupChiTiet(id); break;
                case 'add-test': openPopupLoi(parentId, id); break;
                case 'move-test-main': moveStatus(id, 4, null, resolvedViewId, 'MAIN', null, null, null); break;
                case 'move-test-detail': openPopupChuyenNguoiTest(parentId, id); break;
                case 'move-confirm-main': moveStatus(id, 6, null, resolvedViewId, 'MAIN', null, null, null); break;
                case 'move-confirm-detail': moveStatus(parentId, 6, null, resolvedViewId, 'DETAIL', id, null, null); break;
                case 'approve-detail': DuyetViecChiTiet(id); break;
                case 'quick-confirm': XacNhanNhanh(id); break;
                case 'finish-main': KetThucCongViec(id); break;
                case 'delete-main': XoaViecChinh(id); break;
                case 'delete-detail': XoaViecChiTiet(id); break;
                case 'report-test': BaoCaoKetQuaTest(id); break;
                default: break;
            }
        });
    }
    /* =========================
       POPUP CÔNG VIỆC CHÍNH
       ========================= */
    function bindCongViecMoreToggle() {
        const $btn = $('#btnToggleCongViecMore');
        const $section = $('#qcvCongViecMoreSection');
        if (!$btn.length || !$section.length) return;
        $btn.off('click').on('click', function () {
            const isVisible = $section.is(':visible');
            if (isVisible) {
                $section.stop(true, true).slideUp(180);
                $btn.removeClass('is-expanded');
                $btn.find('i').removeClass('fa-chevron-up').addClass('fa-chevron-down');
                $btn.find('span').text('Hiển thị thêm thông tin bổ sung');
            } else {
                $section.stop(true, true).slideDown(180);
                $btn.addClass('is-expanded');
                $btn.find('i').removeClass('fa-chevron-down').addClass('fa-chevron-up');
                $btn.find('span').text('Thu gọn thông tin bổ sung');
            }
        });
    }
    function initCongViecPopup() {
        const $form = $('#frmQcvCongViec');
        if (!$form.length) return;
        const $popup = $form.closest('.k-window-content');
        initUserPickerByDuAn(
            '#frmQcvCongViec input[name="NguoiThucHienId"]',
            $('#frmQcvCongViec input[name="NguoiThucHienId"]').attr('data-selected') ||
            $('#frmQcvCongViec input[name="NguoiThucHienId"]').val(),
            $popup,
            '/TaiKhoan/GetTaiKhoanNguoiThucHienTaoMoiFromDuAn',
            'Chọn người thực hiện'
        );
        initUserPickerByDuAn(
            '#frmQcvCongViec input[name="NguoiKiemTraId"]',
            $('#frmQcvCongViec input[name="NguoiKiemTraId"]').attr('data-selected') ||
            $('#frmQcvCongViec input[name="NguoiKiemTraId"]').val(),
            $popup,
            '/TaiKhoan/GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn',
            'Chọn người kiểm tra'
        );
        initUserPickerByDuAn(
            '#frmQcvCongViec input[name="AssignTo"]',
            $('#frmQcvCongViec input[name="AssignTo"]').attr('data-selected') ||
            $('#frmQcvCongViec input[name="AssignTo"]').val(),
            $popup,
            '/TaiKhoan/GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn',
            'Chọn người được giao'
        );
        bindCongViecMoreToggle();
        $('.js-qcv-save-congviec').off('click').on('click', saveCongViec);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    function saveCongViec() {
        const $form = $('#frmQcvCongViec');
        if (!$form.length) return;
        const data = serializeForm($form);
        if (!data.TenCongViec || !data.DuKienTuNgay || !data.DuKienDenNgay) {
            notifyWarning('Vui lòng nhập đầy đủ thông tin công việc.');
            return;
        }
        $.post(getControllerUrl() + '/SaveCongViec', data)
            .done(function (rs) {
                if (rs && rs.Data === true) {
                    notifySuccess(rs.Message || 'Lưu công việc thành công.');
                } else {
                    notifyError(rs?.Message || 'Lưu công việc thất bại.');
                }
                closePopup();
                reloadBoard(state.currentViewId);
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Lỗi hệ thống.');
            });
    }
    function openPopupCongViec(viewId) {
        viewId = viewId || state.currentViewId;
        const duAnId = getDuAnId(viewId);
        /* 02/12/2026: tạo công việc dùng CHUNG popup chuẩn QuanLyCongViec (PopupDetail — đủ phân công, kiểm tra, vị trí, đính kèm…);
           đóng popup → nạp lại bảng Kanban. Form riêng PopupCongViec chỉ còn dự phòng khi không có showModal. */
        if (typeof window.showModal === 'function') {
            window.showModal('/QuanLyCongViec/ShowInsertPopup?IsRefresh=false' + (duAnId ? '&DuAnId=' + encodeURIComponent(duAnId) : ''), 'lx');
            setTimeout(function () {
                var w = $('#popupWindowModal').data('kendoWindow');
                if (w) w.one('close', function () { setTimeout(function () { reloadBoard(viewId); }, 300); });
            }, 0);
            return;
        }
        openWindow(
            'Tạo mới công việc',
            getControllerUrl() + '/PopupCongViec?duAnId=' + encodeURIComponent(duAnId || ''),
            '1100px',
            '86vh',
            function () { initCongViecPopup(); }
        );
    }
    function SuaViecChinh(id) {
        if (!id) return;
        openWindow(
            'Sửa công việc',
            getControllerUrl() + '/PopupCongViec?id=' + encodeURIComponent(id),
            '1100px',
            '86vh',
            function () { initCongViecPopup(); }
        );
    }
    function openPopupCongViecEdit(id) {
        if (!id) return;
        openWindow(
            'Cập nhật công việc',
            getControllerUrl() + '/PopupCongViec?id=' + encodeURIComponent(id),
            '1100px',
            '86vh',
            function () { initCongViecPopup(); }
        );
    }
    /* =========================
       CHI TIẾT CÔNG VIỆC
       ========================= */
    function initChiTietPopup() {
        $('.js-qcv-save-chitiet').off('click').on('click', saveChiTiet);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    function saveChiTiet() {
        const $form = $('#frmQcvChiTiet');
        if (!$form.length) return;
        const data = serializeForm($form);
        if (!data.TenCongViecCon || !data.NgayHoanThanh) {
            notifyWarning('Vui lòng nhập đầy đủ thông tin công việc chi tiết.');
            return;
        }
        $.post(getControllerUrl() + '/SaveChiTiet', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Lưu công việc chi tiết thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Lưu công việc chi tiết thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Lưu công việc chi tiết thất bại.');
            });
    }
    function openPopupChiTiet(congViecId) {
        if (!congViecId) return;
        openWindow(
            'Thêm công việc chi tiết',
            getControllerUrl() + '/PopupChiTiet?congViecId=' + encodeURIComponent(congViecId),
            '920px',
            'auto',
            function () { initChiTietPopup(); }
        );
    }
    function SuaViecChiTiet(id) {
        if (!id) return;
        openWindow(
            'Sửa công việc chi tiết',
            getControllerUrl() + '/PopupChiTiet?id=' + encodeURIComponent(id),
            '1100px',
            '86vh',
            function () { initChiTietPopup(); }
        );
    }
    function DuyetViecChiTiet(id) {
        if (!id) {
            notifyWarning('Không tìm thấy công việc chi tiết để duyệt.');
            return;
        }
        $.post(getControllerUrl() + '/DuyetViecChiTiet', { id: id })
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Duyệt công việc thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Duyệt công việc thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Duyệt công việc thất bại.');
            });
    }
    function XoaViecChiTiet(id) {
        if (!id) {
            notifyWarning('Không tìm thấy công việc chi tiết để xóa.');
            return;
        }
        confirmAction('Bạn có chắc chắn muốn xóa công việc chi tiết này không?', function () {
            $.post(getControllerUrl() + '/XoaViecChiTiet', { id: id })
                .done(function (rs) {
                    if (isResponseSuccess(rs)) {
                        notifySuccess(getResponseMessage(rs, 'Xóa việc chi tiết thành công.'));
                        closePopup();
                        reloadBoard(state.currentViewId);
                    } else {
                        notifyError(getResponseMessage(rs, 'Xóa việc chi tiết thất bại.'));
                    }
                })
                .fail(function (xhr) {
                    notifyError(xhr?.responseText || 'Xóa việc chi tiết thất bại.');
                });
        });
    }
    /* =========================
       XÓA / ĐÓNG / MỞ / HOÀN THÀNH
       ========================= */
    function XoaViecChinh(id) {
        if (!id) {
            notifyWarning('Không tìm thấy công việc để xóa.');
            return;
        }
        confirmAction('Bạn có chắc chắn muốn xóa công việc này không?', function () {
            $.post(getControllerUrl() + '/XoaViecChinh', { id: id })
                .done(function (rs) {
                    if (isResponseSuccess(rs)) {
                        notifySuccess(getResponseMessage(rs, 'Xóa việc thành công.'));
                        closePopup();
                        reloadBoard(state.currentViewId);
                    } else {
                        notifyError(getResponseMessage(rs, 'Xóa việc thất bại.'));
                    }
                })
                .fail(function (xhr) {
                    notifyError(xhr?.responseText || 'Xóa việc thất bại.');
                });
        });
    }
    function KetThucCongViec(id) {
        if (!id) {
            notifyWarning('Không tìm thấy công việc để kết thúc.');
            return;
        }
        confirmAction('Bạn có chắc chắn muốn kết thúc công việc này không?', function () {
            $.post(getControllerUrl() + '/KetThucCongViec', { id: id })
                .done(function (rs) {
                    if (isResponseSuccess(rs)) {
                        notifySuccess(getResponseMessage(rs, 'Kết thúc việc thành công.'));
                        closePopup();
                        reloadBoard(state.currentViewId);
                    } else {
                        notifyError(getResponseMessage(rs, 'Kết thúc việc thất bại.'));
                    }
                })
                .fail(function (xhr) {
                    notifyError(xhr?.responseText || 'Kết thúc việc thất bại.');
                });
        });
    }
    function HoanThanhViecChinh(id) {
        confirmAction('Bạn có chắc muốn hoàn thành công việc này?', function () {
            $.post(getControllerUrl() + '/HoanThanhViecChinh', { id: id })
                .done(function (rs) {
                    if (rs?.Success) {
                        notifySuccess(rs.Message || 'Hoàn thành công việc thành công.');
                        reloadBoard(state.currentViewId);
                    } else {
                        notifyError(rs?.Message || 'Hoàn thành công việc thất bại.');
                    }
                })
                .fail(function (xhr) {
                    notifyError(xhr?.responseText || 'Lỗi hệ thống.');
                });
        });
    }
    function XacNhanNhanh(id) {
        if (!id) {
            notifyWarning('Không tìm thấy công việc để xác nhận.');
            return;
        }
        confirmAction('Bạn có chắc chắn muốn xác nhận nhanh công việc này không?', function () {
            $.post(getControllerUrl() + '/XacNhanNhanh', { id: id })
                .done(function (rs) {
                    if (isResponseSuccess(rs)) {
                        notifySuccess(getResponseMessage(rs, 'Xác nhận việc thành công.'));
                        closePopup();
                        reloadBoard(state.currentViewId);
                    } else {
                        notifyError(getResponseMessage(rs, 'Xác nhận việc thất bại.'));
                    }
                })
                .fail(function (xhr) {
                    notifyError(xhr?.responseText || 'Xác nhận việc thất bại.');
                });
        });
    }
    function MoLaiCongViec(id, itemType) {
        if (!id) {
            notifyWarning('Không tìm thấy công việc.');
            return;
        }
        $.post(getControllerUrl() + '/MoLaiCongViec', { id: id, itemType: itemType })
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Mở công việc thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Mở công việc thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Mở công việc thất bại.');
            });
    }
    /* =========================
       GIAO VIỆC / BẮT ĐẦU
       ========================= */
    function GiaoViec() {
        const $form = $('#frmQcvGiaoViec');
        if (!$form.length) return;
        const data = serializeForm($form);
        if (!data.CongViecId) {
            notifyWarning('Không tìm thấy công việc.');
            return;
        }
        $.post(getControllerUrl() + '/GiaoViec', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Giao việc thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Giao việc thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Giao việc thất bại.');
            });
    }
    function openPopupGiaoViec(id) {
        if (!id) return;
        openWindow(
            'Giao việc mới',
            getControllerUrl() + '/PopupGiaoViec?id=' + encodeURIComponent(id),
            '920px',
            'auto',
            function () { initGiaoViecPopup(); }
        );
    }
    function initGiaoViecPopup() {
        const $form = $('#frmQcvGiaoViec');
        if (!$form.length) return;
        const $popup = $form.closest('.k-window-content');
        initUserPickerByDuAn(
            '#frmQcvGiaoViec input[name="NguoiThucHienId"]',
            $('#frmQcvGiaoViec input[name="NguoiThucHienId"]').attr('data-selected') ||
            $('#frmQcvGiaoViec input[name="NguoiThucHienId"]').val(),
            $popup,
            '/TaiKhoan/GetTaiKhoanNguoiThucHienTaoMoiFromDuAn',
            'Chọn người thực hiện'
        );
        initUserPickerByDuAn(
            '#frmQcvGiaoViec input[name="NguoiKiemTraId"]',
            $('#frmQcvGiaoViec input[name="NguoiKiemTraId"]').attr('data-selected') ||
            $('#frmQcvGiaoViec input[name="NguoiKiemTraId"]').val(),
            $popup,
            '/TaiKhoan/GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn',
            'Chọn người kiểm tra'
        );
        initUserPickerByDuAn(
            '#frmQcvGiaoViec input[name="AssignTo"]',
            $('#frmQcvGiaoViec input[name="AssignTo"]').attr('data-selected') ||
            $('#frmQcvGiaoViec input[name="AssignTo"]').val(),
            $popup,
            '/TaiKhoan/GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn',
            'Chọn người được giao'
        );
        $('.js-qcv-save-giao-viec').off('click').on('click', GiaoViec);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    function BatDauCongViec() {
        const $form = $('#frmQcvBatDauCongViec');
        if (!$form.length) return;
        const data = serializeForm($form);
        if (!data.CongViecId) {
            notifyWarning('Không tìm thấy công việc.');
            return;
        }
        $.post(getControllerUrl() + '/BatDauCongViec', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Bắt đầu công việc thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Bắt đầu công việc thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Bắt đầu công việc thất bại.');
            });
    }
    function openPopupBatDauCongViec(id) {
        if (!id) return;
        openWindow(
            'Bắt đầu công việc',
            getControllerUrl() + '/PopupBatDauCongViec?id=' + encodeURIComponent(id),
            '920px',
            'auto',
            function () { initBatDauCongViecPopup(); }
        );
    }
    function initBatDauCongViecPopup() {
        const $form = $('#frmQcvBatDauCongViec');
        if (!$form.length) return;
        $('.js-qcv-save-bat-dau-cong-viec').off('click').on('click', BatDauCongViec);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    /* =========================
       GUI TEST
       ========================= */
    function bindGuiTestMoreToggle() {
        const $btn = $('#btnToggleGuiTestMore');
        const $section = $('#qcvGuiTestMoreSection');
        if (!$btn.length || !$section.length) return;
        $btn.off('click').on('click', function () {
            const isVisible = $section.is(':visible');
            if (isVisible) {
                $section.stop(true, true).slideUp(180);
                $btn.removeClass('is-expanded');
                $btn.find('i').removeClass('fa-chevron-up').addClass('fa-chevron-down');
                $btn.find('span').text('Hiển thị thêm thông tin bổ sung');
            } else {
                $section.stop(true, true).slideDown(180);
                $btn.addClass('is-expanded');
                $btn.find('i').removeClass('fa-chevron-down').addClass('fa-chevron-up');
                $btn.find('span').text('Thu gọn thông tin bổ sung');
            }
        });
    }
    function getGuiTestDateValue(selector) {
        const widget = $(selector).data('kendoDateTimePicker');
        return widget ? widget.value() : null;
    }
    function getGuiTestDropDownValue(selector) {
        const widget = $(selector).data('kendoDropDownList');
        return widget ? widget.value() : $(selector).val();
    }
    function focusGuiTestField(selector) {
        const $el = $(selector);
        if (!$el.length) return;
        const dt = $el.data('kendoDateTimePicker');
        if (dt) return dt.focus();
        const dd = $el.data('kendoDropDownList');
        if (dd) return dd.focus();
        $el.trigger('focus');
    }
    function validateGuiTestForm() {
        const tenGoi = ($('#TenGoi').val() || '').trim();
        const yeuCauTest = ($('#YeuCauTest').val() || '').trim();
        const ngayChuyenTest = getGuiTestDateValue('#NgayChuyenTest');
        const nguoiKiemTraId = getGuiTestDropDownValue('#qcvNguoiKiemTraIdGuiTest');
        if (!tenGoi) {
            notifyWarning('Vui lòng nhập tiêu đề gửi test.');
            focusGuiTestField('#TenGoi');
            return false;
        }
        if (tenGoi.length < 3) {
            notifyWarning('Tiêu đề gửi test phải có ít nhất 3 ký tự.');
            focusGuiTestField('#TenGoi');
            return false;
        }
        if (!yeuCauTest) {
            notifyWarning('Vui lòng nhập yêu cầu test.');
            focusGuiTestField('#YeuCauTest');
            return false;
        }
        if (!ngayChuyenTest) {
            notifyWarning('Vui lòng chọn ngày gửi test.');
            focusGuiTestField('#NgayChuyenTest');
            return false;
        }
        if (!nguoiKiemTraId) {
            notifyWarning('Vui lòng chọn người test.');
            focusGuiTestField('#qcvNguoiKiemTraIdGuiTest');
            return false;
        }
        return true;
    }
    function GuiTest() {
        const $form = $('#frmQcvGuiTest');
        if (!$form.length) return;
        const data = serializeForm($form);
        if (!validateGuiTestForm()) return;
        const ddlNguoiKiemTra = $('[name="NguoiKiemTraId"]').data('kendoDropDownList');
        if (ddlNguoiKiemTra) {
            data.NguoiKiemTraId = ddlNguoiKiemTra.value();
        }
        if (!data.ChiTietCongViecId) {
            notifyWarning('Không tìm thấy công việc chi tiết.');
            return;
        }
        if (!data.NguoiKiemTraId) {
            notifyWarning('Vui lòng chọn người test.');
            return;
        }
        $.post(getControllerUrl() + '/GuiTest', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Gửi test thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Gửi test thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Gửi test thất bại.');
            });
    }
    function openPopupGuiTest(congViecId, chiTietCongViecId) {
        if (!congViecId || !chiTietCongViecId) return;
        openWindow(
            'Chuyển kết quả cho người kiểm tra',
            getControllerUrl() + '/PopupGuiTest?congViecId=' + encodeURIComponent(congViecId) + '&chiTietCongViecId=' + encodeURIComponent(chiTietCongViecId),
            '920px',
            'auto',
            function () { initGuiTestPopup(); }
        );
    }
    function initGuiTestPopup() {
        const $form = $('#frmQcvGuiTest');
        if (!$form.length) return;
        bindGuiTestMoreToggle();
        $('.js-qcv-save-gui-test').off('click').on('click', GuiTest);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    /* =========================
       BÁO CÁO TEST LỖI
       ========================= */
    function bindTestLoiMoreToggle() {
        const $btn = $('#btnToggleTestLoiMore');
        const $section = $('#qcvTestLoiMoreSection');
        if (!$btn.length || !$section.length) return;
        $btn.off('click').on('click', function () {
            const isVisible = $section.is(':visible');
            if (isVisible) {
                $section.stop(true, true).slideUp(180);
                $btn.removeClass('is-expanded');
                $btn.find('i').removeClass('fa-chevron-up').addClass('fa-chevron-down');
                $btn.find('span').text('Hiển thị thêm thông tin bổ sung');
            } else {
                $section.stop(true, true).slideDown(180);
                $btn.addClass('is-expanded');
                $btn.find('i').removeClass('fa-chevron-down').addClass('fa-chevron-up');
                $btn.find('span').text('Thu gọn thông tin bổ sung');
            }
        });
    }
    function validatePopupBaoCaoTestLoi() {
        const tenGoi = ($('#TenGoi').val() || '').trim();
        const moTa = ($('#MoTa').val() || '').trim();
        const ngayTest = getDateTimeValue('#NgayTest');
        const nguoiKiemTraId = getDropDownValue('#qcvNguoiKiemTraIdTestLoi');
        const mucDoId = getDropDownValue('#qcvMucDoIdTestLoi');
        const isOT = $('#IsOT').is(':checked');
        const lyDoOT = ($('#LyDoOT').val() || '').trim();
        const soGioTest = parseFloat($('#SoGioTest').val() || '0');
        if (!tenGoi) {
            notifyWarning('Vui lòng nhập tiêu đề kết quả test.');
            $('#TenGoi').focus();
            return false;
        }
        if (tenGoi.length < 3) {
            notifyWarning('Tiêu đề kết quả test phải có ít nhất 3 ký tự.');
            $('#TenGoi').focus();
            return false;
        }
        if (!ngayTest) {
            notifyWarning('Vui lòng chọn ngày test.');
            return false;
        }
        if (!moTa) {
            notifyWarning('Vui lòng nhập mô tả.');
            $('#MoTa').focus();
            return false;
        }
        if (!nguoiKiemTraId) {
            notifyWarning('Vui lòng chọn người kiểm tra/test.');
            return false;
        }
        if (!mucDoId) {
            notifyWarning('Vui lòng chọn mức độ.');
            return false;
        }
        if (!isNaN(soGioTest) && soGioTest < 0) {
            notifyWarning('Số giờ test không hợp lệ.');
            $('#SoGioTest').focus();
            return false;
        }
        if (isOT && !lyDoOT) {
            notifyWarning('Vui lòng nhập lý do OT.');
            $('#LyDoOT').focus();
            return false;
        }
        return true;
    }
    function saveBaoCaoTestLoi() {
        const $form = $('#frmPopupBaoCaoTestLoi');
        if (!$form.length) return;
        const data = serializeForm($form);
        if (!validatePopupBaoCaoTestLoi()) return;
        const ddlNguoiKiemTra = $('[name="NguoiKiemTraId"]').data('kendoDropDownList');
        if (ddlNguoiKiemTra) {
            data.NguoiKiemTraId = ddlNguoiKiemTra.value();
        }
        if (!data.ChiTietCongViecId) {
            notifyWarning('Không tìm thấy công việc chi tiết.');
            return;
        }
        if (!data.NguoiKiemTraId) {
            notifyWarning('Vui lòng chọn người test.');
            return;
        }
        $.post(getControllerUrl() + '/SaveBaoCaoTestLoi', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Lưu thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Lưu test thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Lưu test thất bại.');
            });
    }
    function openPopupBaoCaoTestLoi(congViecId, chiTietCongViecId) {
        if (!congViecId || !chiTietCongViecId) return;
        openWindow(
            'Lưu kết quả kiểm tra công việc lỗi',
            getControllerUrl() + '/PopupBaoCaoTestLoi?congViecId=' + encodeURIComponent(congViecId) + '&chiTietCongViecId=' + encodeURIComponent(chiTietCongViecId),
            '920px',
            'auto',
            function () { initBaoCaoTestLoiPopup(); }
        );
    }
    function initBaoCaoTestLoiPopup() {
        const $form = $('#frmPopupBaoCaoTestLoi');
        if (!$form.length) return;
        bindTestLoiMoreToggle();
        $('.js-qcv-save-test-loi').off('click').on('click', saveBaoCaoTestLoi);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    /* =========================
       CHUYỂN NGƯỜI TEST
       ========================= */
    function saveChuyenNguoiTest() {
        const $form = $('#frmQcvChuyenNguoiTest');
        if (!$form.length) return;
        const data = serializeForm($form);
        const ddlNguoiKiemTra = $('[name="NguoiKiemTraId"]').data('kendoDropDownList');
        if (ddlNguoiKiemTra) {
            data.NguoiKiemTraId = ddlNguoiKiemTra.value();
        }
        if (!data.ChiTietCongViecId) {
            notifyWarning('Không tìm thấy công việc chi tiết.');
            return;
        }
        if (!data.NguoiKiemTraId) {
            notifyWarning('Vui lòng chọn người test.');
            return;
        }
        $.post(getControllerUrl() + '/SaveChuyenNguoiTest', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Chuyển người test thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Chuyển người test thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Chuyển người test thất bại.');
            });
    }
    function openPopupChuyenNguoiTest(congViecId, chiTietCongViecId) {
        if (!congViecId || !chiTietCongViecId) return;
        openWindow(
            'Chuyển kết quả cho người kiểm tra',
            getControllerUrl() + '/PopupChuyenNguoiTest?congViecId=' + encodeURIComponent(congViecId) + '&chiTietCongViecId=' + encodeURIComponent(chiTietCongViecId),
            '920px',
            'auto',
            function () { initChuyenNguoiTestPopup(); }
        );
    }
    function initChuyenNguoiTestPopup() {
        const $form = $('#frmQcvChuyenNguoiTest');
        if (!$form.length) return;
        $('.js-qcv-save-chuyen-test').off('click').on('click', saveChuyenNguoiTest);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    /* =========================
       PASS TEST / TRẢ LỖI / KQ TEST
       ========================= */
    function savePassTest() {
        const $form = $('#frmQcvPassTest');
        if (!$form.length) return;
        const data = serializeForm($form);
        if (!data.LoiId) {
            notifyWarning('Không tìm thấy bản ghi test.');
            return;
        }
        $.post(getControllerUrl() + '/PassTest', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Pass test thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Pass test thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Pass test thất bại.');
            });
    }
    function openPopupPassTest(loiId) {
        if (!loiId) return;
        openWindow(
            'Pass test',
            getControllerUrl() + '/PopupPassTest?loiId=' + encodeURIComponent(loiId),
            '920px',
            'auto',
            function () { initPassTestPopup(); }
        );
    }
    function initPassTestPopup() {
        const $form = $('#frmQcvPassTest');
        if (!$form.length) return;
        $('.js-qcv-confirm-pass-test').off('click').on('click', savePassTest);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    function TraLoiTest(loiid) {
        if (!loiid) {
            notifyWarning('Thiếu mã lỗi/test.');
            return;
        }
        confirmAction('Bạn có chắc chắn muốn Trả lỗi không?', function () {
            $.post(getControllerUrl() + '/TraLoiTest', { LoiId: loiid })
                .done(function (rs) {
                    if (isResponseSuccess(rs)) {
                        notifySuccess(getResponseMessage(rs, 'Trả lỗi thành công.'));
                        closePopup();
                        reloadBoard(state.currentViewId);
                    } else {
                        notifyError(getResponseMessage(rs, 'Trả lỗi thất bại.'));
                    }
                })
                .fail(function (xhr) {
                    notifyError(xhr?.responseText || 'Trả lỗi thất bại.');
                });
        });
    }
    function saveKetQuaTest() {
        const $form = $('#frmQcvKetQuaTest');
        if (!$form.length) return;
        const data = serializeForm($form);
        const soGioTest = parseFloat(data.SoGioTest);
        if (isNaN(soGioTest) || soGioTest <= 0) {
            notifyWarning('Số giờ test phải lớn hơn 0.');
            $('#SoGioTest').focus();
            return;
        }
        data.TenGoi = (data.TenGoi || '').trim();
        data.MoTa = (data.MoTa || '').trim();
        data.YeuCauTest = (data.YeuCauTest || '').trim();
        if (!data.TenGoi) {
            notifyWarning('Vui lòng nhập kết quả test.');
            $('#TenGoi').focus();
            return;
        }
        if (!data.TrangThaiXuLyId) {
            notifyWarning('Vui lòng chọn kết quả xử lý.');
            return;
        }
        const $btnSave = $('.js-qcv-save-kq-test');
        $btnSave.prop('disabled', true);
        $.post(getControllerUrl() + '/SaveKetQuaTest', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess(getResponseMessage(rs, 'Lưu kết quả test thành công.'));
                    closePopup();
                    reloadBoard(state.currentViewId);
                } else {
                    notifyError(getResponseMessage(rs, 'Lưu kết quả test thất bại.'));
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Lưu kết quả test thất bại.');
            })
            .always(function () {
                $btnSave.prop('disabled', false);
            });
    }
    function BaoCaoKetQuaTest(id) {
        if (!id) return;
        openWindow(
            'Báo cáo kết quả test',
            getControllerUrl() + '/BaoCaoKetQuaTest?id=' + encodeURIComponent(id),
            '920px',
            'auto',
            function () { initBaoCaoKetQuaTestPopup(); }
        );
    }
    function initBaoCaoKetQuaTestPopup() {
        const $form = $('#frmQcvKetQuaTest');
        if (!$form.length) return;
        $('.js-qcv-save-kq-test').off('click').on('click', saveKetQuaTest);
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
        $('#SoGioTest').off('input.qcv').on('input.qcv', function () {
            let val = parseFloat($(this).val());
            if (!isNaN(val) && val < 0) {
                $(this).val(0);
            }
        });
        $('#TrangThaiXuLyId').off('change.qcv').on('change.qcv', function () {
            const val = $(this).val();
            if (val === '5') {
                $('#IsCoLoi').prop('checked', true);
            } else if (val === '6') {
                $('#IsCoLoi').prop('checked', false);
            }
        });
    }
    /* =========================
       FIX / RETEST
       ========================= */
    function capNhatFix(loiId) {
        $.get(getControllerUrl() + '/GetFixInfo', { loiId: loiId })
            .done(function (rs) {
                let noiDungFix = '';
                let soGioFix = 0;
                if (rs) {
                    noiDungFix = rs.NoiDungFix || '';
                    soGioFix = rs.SoGioFix || 0;
                }
                const popup = $('<div/>').kendoWindow({
                    title: 'Cập nhật Fix',
                    modal: true,
                    width: '500px',
                    actions: ['Close'],
                    close: function () {
                        this.destroy();
                    }
                }).data('kendoWindow');
                popup.content(`
                    <div class="p-3">
                        <label>Nội dung Fix</label>
                        <textarea id="noiDungFix" class="k-textbox w-100 card-copy no-drag" rows="4">${escapeHtml(noiDungFix)}</textarea>
                        <label class="mt-2">Số giờ Fix</label>
                        <input id="soGioFix" type="number" class="k-textbox w-100 card-copy no-drag" value="${soGioFix}" />
                        <div class="text-right mt-3">
                            <button class="btn btn-primary" onclick="QCVPRO.saveFix('${loiId}')">Lưu</button>
                        </div>
                    </div>
                `);
                popup.center().open();
                if (noiDungFix) {
                    setTimeout(function () {
                        $('#noiDungFix').addClass('has-value');
                    }, 100);
                }
            })
            .fail(function () {
                notifyError('Không load được dữ liệu fix');
            });
    }
    function saveFix(loiId) {
        const data = {
            Id: loiId,
            NoiDungFix: $('#noiDungFix').val(),
            SoGioFix: parseFloat($('#soGioFix').val() || 0)
        };
        if (!data.NoiDungFix) {
            notifyWarning('Vui lòng nhập nội dung fix');
            return;
        }
        $.post(getControllerUrl() + '/CapNhatFix', data)
            .done(function (rs) {
                if (isResponseSuccess(rs)) {
                    notifySuccess('Đã cập nhật fix');
                    reloadBoard(state.currentViewId);
                    $('.k-window-content').each(function () {
                        const win = $(this).data('kendoWindow');
                        if (win) win.close();
                    });
                } else {
                    notifyError(rs?.Message || rs?.message || 'Không cập nhật được fix.');
                }
            })
            .fail(function (xhr) {
                notifyError(xhr?.responseText || 'Không cập nhật được fix.');
            });
    }
    function GuiLaiTest(loiId) {
        confirmAction('Xác nhận gửi lại test?', function () {
            $.post(getControllerUrl() + '/GuiLaiTest', { id: loiId })
                .done(function (rs) {
                    if (isResponseSuccess(rs)) {
                        notifySuccess('Đã gửi lại test');
                        reloadBoard(state.currentViewId);
                    } else {
                        notifyError(rs?.Message || rs?.message || 'Gửi lại test thất bại.');
                    }
                })
                .fail(function (xhr) {
                    notifyError(xhr?.responseText || 'Gửi lại test thất bại.');
                });
        });
    }
    /* =========================
       LỖI / TEST POPUP KHÁC
       ========================= */
    function openPopupLoi(congViecId, chiTietCongViecId) {
        if (!congViecId || !chiTietCongViecId) return;
        openWindow(
            'Test / Fix lỗi',
            getControllerUrl() + '/PopupLoi?congViecId=' + encodeURIComponent(congViecId) + '&chiTietCongViecId=' + encodeURIComponent(chiTietCongViecId),
            '980px',
            'auto',
            function () { initLoiPopup(); }
        );
    }
    function initLoiPopup() {
        $('.js-qcv-close-popup').off('click').on('click', closePopup);
    }
    /* =========================
       CÂY VIỆC
       ========================= */
    function openTree(congViecId) {
        if (!congViecId) return;
        openWindow(
            'Cây luân chuyển công việc',
            getControllerUrl() + '/CayGiaoViec?id=' + encodeURIComponent(congViecId),
            '1280px',
            '88vh'
        );
    }
    /* =========================
       FILTER CHANGE
       ========================= */
    function onFilterChange(e) {
        const element = e.sender.element;
        const viewId = element.attr('data_viewid') || element.data('viewid');
        if (!viewId) return;
        clearCongViecId();
        clearRootId();
        reloadBoard(viewId);
    }
    /* =========================
       INSIGHTS PANEL
       ========================= */

    function bindLightweightCardEvents(viewId) {
        const root = getViewRoot(viewId);
        root.off('click.qcvexpand', '.qcv-expandable-toggle').on('click.qcvexpand', '.qcv-expandable-toggle', function (e) {
            e.preventDefault(); e.stopPropagation();
            const wrap = $(this).closest('.qcv-expandable');
            const expanded = !wrap.hasClass('is-expanded');
            wrap.toggleClass('is-expanded', expanded).attr('data-expanded', String(expanded));
            $(this).text(expanded ? 'Thu gọn' : 'Xem thêm');
        });
    }
    function peopleMeta(card) {
        // These fields must describe the project lead, never the assignee.
        return {
            department: String(card.attr('data-phongbanid') || card.attr('data-department-id') || ''),
            departmentName: String(card.attr('data-phongban') || card.attr('data-department') || 'Chưa có phòng ban'),
            manager: String(card.attr('data-chutriid') || card.attr('data-manager-id') || card.attr('data-manager') || ''),
            managerName: String(card.attr('data-chutri') || card.attr('data-manager') || 'Chưa có người chủ trì')
        };
    }
    function buildPeopleTree(viewId) {
        const root = getViewRoot(viewId), host = root.find('[data-qcv-tree]');
        const groups = new Map();
        getBoardWrap(viewId).find('.qcv-card').each(function () {
            const m = peopleMeta($(this));
            if (!groups.has(m.department)) groups.set(m.department, { name: m.departmentName, count: 0, people: new Map() });
            const g = groups.get(m.department); g.count++;
            if (!g.people.has(m.manager)) g.people.set(m.manager, { name: m.managerName, count: 0 });
            g.people.get(m.manager).count++;
        });
        const selected = root.data('peopleFilter') || { department: null, manager: null };
        const expanded = new Set(host.find('details[open]').map(function () { return $(this).attr('data-department'); }).get());
        host.empty();
        function option(label, count, department, manager) {
            return $('<button type="button" class="list-group-item list-group-item-action border-0 rounded d-flex align-items-center justify-content-between py-2 px-2 small"></button>')
                .append($('<span class="text-truncate mr-1"></span>').text(label), $('<span class="badge badge-light"></span>').text(count))
                .toggleClass('active', selected.department === department && selected.manager === manager)
                .attr('aria-pressed', String(selected.department === department && selected.manager === manager))
                .on('click', function () { root.data('peopleFilter', { department, manager }); applyDashboardFilter(viewId); host.find('button').removeClass('active').attr('aria-pressed', 'false'); $(this).addClass('active').attr('aria-pressed', 'true'); });
        }
        host.append(option('Tất cả', getBoardWrap(viewId).find('.qcv-card').length, null, null));
        Array.from(groups).sort((a, b) => a[1].name.localeCompare(b[1].name, 'vi')).forEach(function (entry) {
            const id = entry[0], g = entry[1];
            const detail = $('<details class="mb-1"></details>').attr('data-department', id).prop('open', expanded.has(id) || selected.department === id);
            detail.append($('<summary class="small font-weight-bold py-2"></summary>').text(g.name + ' (' + g.count + ')'));
            const list = $('<div class="list-group list-group-flush pl-2 border-left"></div>');
            list.append(option('Cả phòng', g.count, id, null));
            Array.from(g.people).sort((a, b) => a[1].name.localeCompare(b[1].name, 'vi')).forEach(x => list.append(option(x[1].name, x[1].count, id, x[0])));
            detail.append(list); host.append(detail);
        });
        root.find('[data-qcv-tree-note]').text('Cây lọc trên công việc đã tải. Mở từng phòng để chọn người chủ trì.');
        searchPeopleTree(root);
    }
    function searchPeopleTree(root) {
        const normalize = s => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').toLowerCase();
        const q = normalize(root.find('[data-qcv-tree-search]').val());
        root.find('[data-qcv-tree] details').each(function () {
            const d = $(this), departmentMatch = normalize(d.children('summary').text()).includes(q);
            let any = false;
            d.find('button').each(function () { const match = !q || departmentMatch || normalize($(this).text()).includes(q); $(this).toggleClass('d-none', !match); any = any || match; });
            d.toggleClass('d-none', !any); if (q && any) d.prop('open', true);
        });
    }
    function prepareCompactBoard(viewId) {
        const root = getViewRoot(viewId), board = getBoardWrap(viewId);
        const add = (selector, classes) => board.find(selector).addClass(classes);
        add('.qcv-board', 'd-flex flex-nowrap flex-grow-1 overflow-auto');
        // The partial may wrap the lanes; flatten only known non-interactive layout wrappers.
        board.find('.qcv-board-wrap').addClass('d-flex flex-column flex-grow-1 overflow-hidden');
        board.find('.qcv-board').attr('data-qcv-lanes', '');
        // Legacy partials can contain inline color literals. Theme is now owned by root.css.
        board.find('[style]').each(function () {
            const style = this.style;
            ['color', 'background', 'background-color', 'border-color', 'box-shadow', 'filter', 'backdrop-filter'].forEach(function (name) { style.removeProperty(name); });
        });
        add('.qcv-col', 'card d-flex flex-column flex-shrink-0 overflow-hidden');
        add('.qcv-col-head', 'card-header p-2 flex-shrink-0');
        add('.qcv-col-body', 'card-body p-2 flex-grow-1 overflow-auto');
        add('.qcv-col-title', 'small font-weight-bold');
        add('.qcv-col-head-top,.qcv-col-title-group', 'd-flex align-items-center justify-content-between');
        add('.qcv-col-count', 'badge badge-secondary ml-2');
        add('.qcv-group-separator', 'alert alert-light small p-2 mb-2');
        board.find('.qcv-group-separator').attr('data-qcv-group', '');
        const presentation = {
            '.qcv-card-type': 'd-flex flex-wrap align-items-center mb-2',
            '.qcv-card-parent': 'small text-muted mb-2',
            '.qcv-card-foot,.qcv-card-dates,.qcv-card-date': 'small text-muted mt-2',
            '.qcv-card-meta-min,.qcv-card-meta,.qcv-meta-min-line,.qcv-meta-line': 'small text-muted',
            '.qcv-card-top': 'd-flex justify-content-between align-items-start',
            '.qcv-card-actions,.qcv-action-group': 'd-flex flex-wrap align-items-center',
            '.qcv-card-progress': 'small text-muted',
            '.qcv-card-id': 'small text-muted',
            '.qcv-card-label': 'small text-muted'
        };
        Object.keys(presentation).forEach(function (selector) { add(selector, presentation[selector]); });
        board.find('.qcv-card-parent').attr('data-qcv-parent', '');
        board.find('.qcv-card-type').attr('data-qcv-type', '');
        board.find('.qcv-card-foot,.qcv-card-dates,.qcv-card-date').attr('data-qcv-date', '');
        board.find('.qcv-card-meta-min,.qcv-card-meta,.qcv-card-progress').attr('data-qcv-secondary', '').addClass('d-none');

        add('.qcv-card', 'card mb-2');
        add('.qcv-card-inner', 'p-2');
        add('.qcv-card-title,.qcv-card-title-min,.qcv-card-title-compact', 'small font-weight-bold');
        add('.qcv-card-more-btn', 'btn btn-light btn-sm w-100');
        board.find('.qcv-card').each(function () {
            const card = $(this), extra = card.find('.qcv-card-extra');
            card.attr('data-qcv-task', '');
            if (!card.find('[data-qcv-drag-handle]').length) card.prepend('<button type="button" class="btn btn-tool btn-xs float-right d-none" data-qcv-drag-handle aria-label="Kéo chuyển trạng thái" title="Kéo chuyển trạng thái"><i class="fas fa-grip-vertical"></i></button>');
            card.find('[data-qcv-drag-handle]').toggleClass('d-none', !dragEnabled).removeClass('float-right').addClass('position-absolute');
            card.find('.qcv-card-title,.qcv-card-title-min,.qcv-card-title-compact').attr('data-qcv-task-title', '');
            card.find('.qcv-card-project,.qcv-project-name').attr('data-qcv-project-title', '');
            card.find('.qcv-card-actions,.qcv-action-group').addClass('d-flex flex-wrap');
            card.find('.qcv-card-type').addClass('small text-muted mb-1');
            card.find('.qcv-card-strip,.qcv-col-dot').prop('hidden', true);
            card.find('.qcv-card-parent').addClass('d-none').attr('data-qcv-secondary', '');
            card.find('.qcv-card-more-btn').attr('data-qcv-expand', '');
            card.find('.qcv-card-meta,.qcv-card-meta-min,.qcv-card-stats,.qcv-card-id,.qcv-card-desc,.qcv-card-progress').attr('data-qcv-secondary', '').addClass('d-none');
            extra.prop('hidden', true);
            card.find('.qcv-card-more-btn').attr('aria-expanded', 'false');
        });
        root.find('[data-qcv-expand-all]').attr('aria-expanded', 'false').text('Mở rộng thẻ');
    }
    function bindCompactWorkspace(viewId) {
        const root = getViewRoot(viewId);
        root.off('.qcvcompact');
        root.on('click.qcvcompact', '[data-qcv-toggle-left]', function () {
            const panel = root.find('[data-qcv-left]'), hidden = !panel.hasClass('d-none');
            panel.toggleClass('d-none', hidden);
            root.find('[data-qcv-toggle-left]').attr('aria-expanded', String(!hidden));
            try { localStorage.setItem('QCVPRO_LEFT_HIDDEN', hidden ? '1' : '0'); } catch (_) { }
            $(window).trigger('resize');
        });
        try { if (localStorage.getItem('QCVPRO_LEFT_HIDDEN') === '1') root.find('[data-qcv-left]').addClass('d-none'); } catch (_) { }
        root.find('[data-qcv-toggle-left]').attr('aria-expanded', String(!root.find('[data-qcv-left]').hasClass('d-none')));
        root.on('click.qcvcompact', '[data-qcv-drag-toggle]', function () {
            dragEnabled = !dragEnabled;
            $(this).toggleClass('active', dragEnabled).attr('aria-pressed', String(dragEnabled));
            root.find('[data-qcv-drag-handle]').toggleClass('d-none', !dragEnabled);
            if (dragEnabled) initSortable(viewId);
            else { stopBoardAutoScroll(); root.find('.qcv-sortable').each(function () { const widget = $(this).data('kendoSortable'); if (widget) widget.destroy(); }); }
        });
        root.on('input.qcvcompact', '[data-qcv-tree-search]', function () { searchPeopleTree(root); });
        root.on('click.qcvcompact', '[data-qcv-expand-all]', function () {
            const expanded = $(this).attr('aria-expanded') !== 'true';
            $(this).attr('aria-expanded', String(expanded)).text(expanded ? 'Thu gọn thẻ' : 'Mở rộng thẻ');
            root.find('.qcv-card-more-btn').filter(function () { return $(this).attr('aria-expanded') !== String(expanded); }).trigger('click');
            root.find('[data-qcv-secondary]').toggleClass('d-none', !expanded);
        });
    }

    function applyInsightsState(viewId, collapsed, persist) {
        const root = getViewRoot(viewId);
        if (!root.length) return;
        const isCollapsed = !!collapsed;
        root.find('#qcvInsights_' + viewId).toggleClass('d-none', isCollapsed);

        const btn = root.find('#qcvInsightsToggle_' + viewId);
        const icon = btn.find('i');
        btn.attr('aria-expanded', (!isCollapsed).toString());
        btn.attr('title', isCollapsed ? 'Mở bảng điều hành' : 'Ẩn bảng điều hành');
        btn.toggleClass('active', !isCollapsed);
        if (persist !== false) {
            try { localStorage.setItem('QCVPRO_INSIGHTS_COLLAPSED', isCollapsed ? '1' : '0'); } catch (_) { }
        }
        if (window.requestAnimationFrame) requestAnimationFrame(function () { $(window).trigger('resize'); });
    }
    function toggleInsights(viewId) {
        const resolvedViewId = viewId || state.currentViewId;
        const root = getViewRoot(resolvedViewId);
        if (!root.length) return;
        applyInsightsState(resolvedViewId, !root.find('#qcvInsights_' + resolvedViewId).hasClass('d-none'), true);
    }
    function restoreInsightsState(viewId) {
        let collapsed = false;
        try { collapsed = localStorage.getItem('QCVPRO_INSIGHTS_COLLAPSED') === '1'; } catch (_) { }
        applyInsightsState(viewId, collapsed, false);
    }
    /* =========================
       GIAO DIỆN CÔNG VIỆC
       Ba cách xem (Cần làm, Bảng, Danh sách), lọc nhanh theo người, khung chi tiết bên phải.
       Nghiệp vụ vẫn dùng các hàm ở trên; phần này chỉ trình bày lại thẻ máy chủ trả về.
       ========================= */
    const qvTT = {};
    function qvCo(viewId) { return getViewRoot(viewId).hasClass('qv'); }
    function qvS(viewId) { return qvTT[viewId] || (qvTT[viewId] = { xem: 'bang', ai: '', cot: null, gon: {}, dongNhom: {}, nhom: 'tt', chuTri: '' }); }
    function qvNho(k, v) { try { if (v === undefined) return localStorage.getItem('qv' + k); localStorage.setItem('qv' + k, v); } catch (_) { } return null; }
    function qvChu(t) { const p = String(t || '').trim().split(/\s+/).filter(Boolean); return p.length ? ((p.length > 1 ? p[p.length - 2].charAt(0) : '') + p[p.length - 1].charAt(0)).toUpperCase() : '?'; }
    function qvNgay(v) { const d = parseBoardDate(v); return d ? ('0' + d.getDate()).slice(-2) + '/' + ('0' + (d.getMonth() + 1)).slice(-2) + '/' + d.getFullYear() : ''; }
    function qvA(v) { return htmlEncode(v).replace(/'/g, '&#39;').replace(/"/g, '&quot;'); }
    function qvHop(viewId, $c) {
        if (!qvCo(viewId)) return true;
        const s = qvS(viewId);
        return (!s.ai || $c.attr('data-' + s.ai) === '1') && (!s.chuTri || $c.attr('data-manager') === s.chuTri) && qvSprintHop(s, $c);
    }
    // ===== SPRINT = giai đoạn dự án (DM_GIAIDOANDUAN) + khung thời gian (2 tuần, tuần, tháng, tùy chọn). Lọc trên thẻ đã tải, không bảng mới =====
    // Sprint 2 tuần đánh số từ thứ Hai 01/01/2024: Sprint này/trước/sau là 14 ngày chứa hôm nay / liền trước / liền sau.
    function qvSprintKhoang(loai, tu, den) {
        const h = new Date(); h.setHours(0, 0, 0, 0);
        const cong = function (d, n) { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
        if (loai === 'nay' || loai === 'truoc' || loai === 'sau') {
            const goc = new Date(2024, 0, 1), n = Math.floor(Math.round((h - goc) / 864e5) / 14) + (loai === 'truoc' ? -1 : loai === 'sau' ? 1 : 0);
            const a = cong(goc, n * 14); return { tu: a, den: cong(a, 13), so: n + 1 };
        }
        if (loai === 'tuan') { const a = cong(h, -((h.getDay() + 6) % 7)); return { tu: a, den: cong(a, 6) }; }
        if (loai === 'thang') return { tu: new Date(h.getFullYear(), h.getMonth(), 1), den: new Date(h.getFullYear(), h.getMonth() + 1, 0) };
        if (loai === 'tuy') { const a = parseBoardDate(tu), b = parseBoardDate(den); return a || b ? { tu: a, den: b } : null; }
        return null;
    }
    function qvSprintNhan(k) {
        const f = function (d) { return d ? ('0' + d.getDate()).slice(-2) + '/' + ('0' + (d.getMonth() + 1)).slice(-2) : '…'; };
        return (k.so ? 'Sprint ' + k.so + ' · ' : '') + f(k.tu) + '–' + f(k.den);
    }
    // Thẻ thuộc sprint khi khoảng [bắt đầu, hạn] giao với khung; thẻ chưa có ngày nào thì ẩn khi đang lọc theo thời gian
    function qvSprintHop(s, $c) {
        if (s.giaiDoan && String($c.attr('data-giaidoan') || '').toLowerCase() !== s.giaiDoan) return false;
        const k = s.sprint; if (!k) return true;
        const bd = parseBoardDate($c.attr('data-startdate')), han = parseBoardDate($c.attr('data-duedate'));
        const a = bd || han, b = han || bd; if (!a) return false;
        return (!k.den || a <= k.den) && (!k.tu || b >= k.tu);
    }
    function qvSprintUi(viewId) {
        const root = getViewRoot(viewId), s = qvS(viewId);
        if (root.find('[data-qv-sprint]').length) return;
        const cho = root.find('[data-qv-chutri]').closest('label'); if (!cho.length) return;
        const k = function (l) { const x = qvSprintKhoang(l); return x ? ' (' + qvSprintNhan(x) + ')' : ''; };
        cho.after('<label>Giai đoạn<select class="form-control" data-qv-giaidoan aria-label="Giai đoạn dự án"><option value="">Tất cả</option></select></label>' +
            '<label>Sprint<select class="form-control" data-qv-sprint aria-label="Sprint"><option value="">Mọi thời gian</option><option value="nay">Sprint này' + k('nay') + '</option><option value="truoc">Sprint trước' + k('truoc') + '</option><option value="sau">Sprint sau' + k('sau') + '</option><option value="tuan">Tuần này</option><option value="thang">Tháng này</option><option value="tuy">Tùy chọn từ – đến</option></select></label>' +
            '<label class="d-none" data-qv-sprint-tuy>Từ – đến<span class="d-flex" style="gap:6px"><input type="date" class="form-control" data-qv-sprint-tu aria-label="Từ ngày" /><input type="date" class="form-control" data-qv-sprint-den aria-label="Đến ngày" /></span></label>');
        root.find('[data-qv-sprint]').val(s.sprintLoai || '');
        root.find('[data-qv-sprint-tuy]').toggleClass('d-none', s.sprintLoai !== 'tuy');
    }
    function qvSprintDat(viewId) {
        const root = getViewRoot(viewId), s = qvS(viewId);
        s.sprintLoai = root.find('[data-qv-sprint]').val() || '';
        root.find('[data-qv-sprint-tuy]').toggleClass('d-none', s.sprintLoai !== 'tuy');
        s.sprint = qvSprintKhoang(s.sprintLoai, root.find('[data-qv-sprint-tu]').val(), root.find('[data-qv-sprint-den]').val());
        updateDashboard(viewId);
    }
    function qvKhoiDong(viewId) {
        if (!qvCo(viewId)) return;
        const root = getViewRoot(viewId), s = qvS(viewId), ql = state.currentUser.isTruongPhong || state.currentUser.isCEO;
        s.xem = qvNho('Xem') || 'bang'; s.ai = qvNho('Ai'); if (s.ai === null) s.ai = ql ? '' : 'toi'; s.nhom = qvNho('Nhom') || 'tt'; s.lan = qvNho('Lan') || ''; s.dongLan = {};
        try { s.gon = JSON.parse(qvNho('Gon') || '{}'); } catch (_) { s.gon = {}; }
        dragEnabled = !!(window.matchMedia && matchMedia('(pointer: fine) and (min-width: 992px)').matches);
        root.off('.qv')
            .on('click.qv', '[data-qv-xem]', function () { s.xem = this.getAttribute('data-qv-xem'); qvNho('Xem', s.xem); qvVe(viewId); })
            .on('click.qv', '[data-qv-ai]', function () { s.ai = this.getAttribute('data-qv-ai'); qvNho('Ai', s.ai); updateDashboard(viewId); })
            .on('click.qv', '[data-qv="tai"]', function () { reloadBoard(viewId); })
            .on('click.qv', '[data-qv="them"]', function () { openPopupCongViec(viewId); })
            .on('click.qv', '[data-qv="loc"]', function () { const k = root.find('.qv-khungloc').toggleClass('d-none'); $(this).attr('aria-expanded', String(!k.hasClass('d-none'))); })
            .on('click.qv', '[data-qv="xoaloc"]', function () { qvBoLoc(viewId); })
            .on('click.qv', '[data-qv-bo]', function () { qvBoLoc(viewId, this.getAttribute('data-qv-bo')); })
            .on('change.qv', '[data-qv-chutri]', function () { s.chuTri = this.value; updateDashboard(viewId); })
            .on('change.qv', '[data-qv-giaidoan]', function () { s.giaiDoan = String(this.value || '').toLowerCase(); updateDashboard(viewId); })
            .on('change.qv', '[data-qv-sprint], [data-qv-sprint-tu], [data-qv-sprint-den]', function () { qvSprintDat(viewId); })
            .on('change.qv', '[data-qv-nhom]', function () { s.nhom = this.value; qvNho('Nhom', s.nhom); qvVe(viewId); })
            .on('change.qv', '[data-qv-lan]', function () { s.lan = this.value; s.dongLan = {}; qvNho('Lan', s.lan); qvLan(viewId); })
            .on('click.qv', '[data-qv-lanbat]', function () { const k = $(this).closest('.qv-lan').attr('data-k'); s.dongLan[k] = !s.dongLan[k]; qvLan(viewId); })
            .on('click.qv', '[data-qv-gon]', function () { const c = $(this).closest('.qv-col'), id = c.attr('data-statusid'); s.gon[id] = !s.gon[id]; qvNho('Gon', JSON.stringify(s.gon)); qvCot(viewId); qvLanCanh(viewId); })
            .on('click.qv', '[data-qv-chot]', function () { s.cot = this.getAttribute('data-qv-chot'); qvCot(viewId); qvLanCanh(viewId); })
            .on('click.qv', '[data-qv-dongnhom]', function () { const k = this.getAttribute('data-qv-dongnhom'); s.dongNhom[k] = !s.dongNhom[k]; qvVe(viewId); })
            .on('click.qv', '.qv-the, .qv-dong', function (e) { if ($(e.target).closest('button, a, input, select, label, .qcv-card-actions').length) return; qvMo(viewId, qvThe(viewId, this)); })
            .on('keydown.qv', '.qv-the, .qv-dong', function (e) { if (e.key === 'Enter' && e.target === this) qvMo(viewId, qvThe(viewId, this)); })
            .on('click.qv', '[data-qv-dong]', function () { qvDong(viewId); })
            .on('click.qv', '[data-qv-lien]', function () { qvMo(viewId, getBoardWrap(viewId).find('.qv-the[data-i="' + this.getAttribute('data-qv-lien') + '"]')); })
            .on('click.qv', '[data-qv-sua]', function () { qvSua(qvThe(viewId, this)); })
            .on('click.qv', '[data-qv-cay]', function () { openTree(this.getAttribute('data-qv-cay')); });
        $(document).off('keydown.qv').on('keydown.qv', function (e) {
            if (!document.getElementById(viewId) || $('.k-window:visible').length) return;
            const dangGo = /^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName) || e.target.isContentEditable;
            if (e.key === 'Escape') qvDong(viewId);
            else if (!dangGo && e.key === '/') { e.preventDefault(); $('#txtKeyword_' + viewId).trigger('focus'); }
        });
    }
    function qvThe(viewId, el) { const i = $(el).closest('[data-i]').attr('data-i'); return getBoardWrap(viewId).find('.qv-the[data-i="' + i + '"]'); }
    function qvSua($c) {
        const m = getCardMeta($c), t = normalizeItemType(m.itemType);
        if (isMainType(t)) openPopupCongViecEdit(m.id);
        else if (isDetailType(t)) SuaViecChiTiet(m.chiTietId || m.id);
        else { const n = $c.find('.qcv-card-actions').find('button, a, [data-action]').first(); n.length ? n[0].click() : openPopupLoi(m.id, m.chiTietId); }
    }
    // Sau khi máy chủ trả bảng: đánh số thẻ, điền chữ tắt, danh sách phụ trách
    function qvSauTai(viewId) {
        if (!qvCo(viewId)) return;
        const root = getViewRoot(viewId), s = qvS(viewId), ten = {};
        getBoardWrap(viewId).find('.qv-the').each(function (i) { $(this).attr('data-i', i); const m = $(this).attr('data-manager'); if (m) ten[m] = (ten[m] || 0) + 1; });
        root.find('.qv-ai[data-ten]').each(function () { $(this).text(qvChu($(this).attr('data-ten'))); });
        const ds = Object.keys(ten).sort(function (a, b) { return a.localeCompare(b, 'vi'); });
        if (s.chuTri && !ten[s.chuTri]) s.chuTri = '';
        root.find('[data-qv-chutri]').html('<option value="">Tất cả</option>' + ds.map(function (x) { return '<option value="' + qvA(x) + '"' + (x === s.chuTri ? ' selected' : '') + '>' + htmlEncode(x) + ' (' + ten[x] + ')</option>'; }).join(''));
        // Giai đoạn có trong bảng đang tải (tên kèm số thẻ)
        qvSprintUi(viewId);
        const gd = {};
        getBoardWrap(viewId).find('.qv-the').each(function () { const id = String($(this).attr('data-giaidoan') || '').toLowerCase(); if (id) { const g = gd[id] || (gd[id] = { ten: $(this).attr('data-tengiaidoan') || 'Giai đoạn', n: 0 }); g.n++; } });
        if (s.giaiDoan && !gd[s.giaiDoan]) s.giaiDoan = '';
        root.find('[data-qv-giaidoan]').html('<option value="">Tất cả</option>' + Object.keys(gd).sort(function (a, b) { return gd[a].ten.localeCompare(gd[b].ten, 'vi'); }).map(function (id) { return '<option value="' + qvA(id) + '"' + (id === s.giaiDoan ? ' selected' : '') + '>' + htmlEncode(gd[id].ten) + ' (' + gd[id].n + ')</option>'; }).join(''));
        qvDong(viewId);
    }
    function qvDem(viewId) {
        const root = getViewRoot(viewId), c = getBoardWrap(viewId).find('.qv-the');
        ['toi', 'kiem', 'phu'].forEach(function (k) { root.find('[data-qv-n="' + k + '"]').text(c.filter('[data-' + k + '="1"]').length); });
        root.find('[data-qv-n="het"]').text(c.length);
    }
    function qvLoc(viewId) {
        const l = []; [['ddlDuAn_', 'Dự án'], ['ddlNguoiThucHien_', 'Thực hiện'], ['ddlNguoiKiemTra_', 'Kiểm tra'], ['ddlAssignTo_', 'Phụ trách']].forEach(function (x) { const w = $('#' + x[0] + viewId).data('kendoDropDownList'); if (w && w.value()) l.push([x[0], x[1] + ': ' + w.text()]); });
        const nam = $('#ddlNam_' + viewId).data('kendoDropDownList'); if (nam && nam.value() !== String(new Date().getFullYear())) l.push(['ddlNam_', nam.value() ? 'Năm ' + nam.value() : 'Mọi năm']);
        if (qvS(viewId).chuTri) l.push(['chutri', 'Phụ trách dự án: ' + qvS(viewId).chuTri]);
        if (qvS(viewId).giaiDoan) l.push(['giaidoan', 'Giai đoạn: ' + (getViewRoot(viewId).find('[data-qv-giaidoan] option:selected').text().replace(/ \(\d+\)$/, '') || '')]);
        if (qvS(viewId).sprint) l.push(['sprint', qvSprintNhan(qvS(viewId).sprint)]);
        if (!$('#chkMain_' + viewId).is(':checked')) l.push(['chkMain_', 'Ẩn việc chính']);
        if (!$('#chkDetail_' + viewId).is(':checked')) l.push(['chkDetail_', 'Ẩn việc chi tiết']);
        if (!$('#chkOpen_' + viewId).is(':checked')) l.push(['chkOpen_', 'Ẩn việc đang mở']);
        if ($('#chkDone_' + viewId).is(':checked')) l.push(['chkDone_', 'Có việc đã hoàn thành']);
        if (state.currentCongViecId) l.push(['viec', 'Một công việc']);
        return l;
    }
    function qvBoLoc(viewId, k) {
        const l = k ? [[k]] : qvLoc(viewId);
        l.forEach(function (x) {
            if (x[0] === 'chutri') qvS(viewId).chuTri = '';
            else if (x[0] === 'giaidoan') { qvS(viewId).giaiDoan = ''; getViewRoot(viewId).find('[data-qv-giaidoan]').val(''); }
            else if (x[0] === 'sprint') { const s0 = qvS(viewId); s0.sprint = null; s0.sprintLoai = ''; getViewRoot(viewId).find('[data-qv-sprint]').val('').end().find('[data-qv-sprint-tu], [data-qv-sprint-den]').val('').end().find('[data-qv-sprint-tuy]').addClass('d-none'); }
            else if (x[0] === 'viec') clearCongViecId();
            else if (x[0] === 'ddlNam_') $('#ddlNam_' + viewId).data('kendoDropDownList').value(String(new Date().getFullYear()));
            else if (x[0].indexOf('ddl') === 0) { const w = $('#' + x[0] + viewId).data('kendoDropDownList'); if (w) w.value(''); }
            else $('#' + x[0] + viewId).prop('checked', x[0] !== 'chkDone_');
        });
        if (!k) { $('#txtKeyword_' + viewId).val(''); state.ui.dashboardFilter = 'all'; }
        if (k === 'chutri' || k === 'giaidoan' || k === 'sprint') updateDashboard(viewId); else reloadBoard(viewId);
    }
    function qvCot(viewId) {
        const root = getViewRoot(viewId), s = qvS(viewId), cot = getBoardWrap(viewId).find('.qv-col'), ds = cot.map(function () { const c = $(this), id = c.attr('data-statusid'), n = c.find('.qv-the:not(.qcv-dashboard-hidden)').length; c.find('[data-qv-dem]').text(n); c.toggleClass('is-gon', !!s.gon[id]).toggleClass('is-trong', !n); c.find('[data-qv-gon]').attr('aria-expanded', String(!s.gon[id])); return { id: id, ten: c.attr('data-ten'), n: n }; }).get();
        if (!ds.some(function (x) { return x.id === s.cot; })) s.cot = (ds.filter(function (x) { return x.n; })[0] || ds[0] || {}).id;
        cot.each(function () { $(this).toggleClass('is-chon', $(this).attr('data-statusid') === s.cot); });
        root.find('[data-qv-cot]').toggleClass('d-none', s.xem !== 'bang').html(ds.map(function (x) { return '<button type="button" role="tab" data-qv-chot="' + x.id + '" aria-selected="' + (x.id === s.cot) + '">' + htmlEncode(x.ten) + ' <b>' + x.n + '</b></button>'; }).join(''));
    }
    function qvDongHtml($c) {
        const a = function (k) { return $c.attr('data-' + k) || ''; }, nut = $c.find('.qcv-card-actions').find('button, a, [data-action]').first(), han = a('duedate'), td = a('td');
        return '<div class="qv-dong' + ($c.hasClass('is-overdue') ? ' is-overdue' : '') + '" data-i="' + a('i') + '" tabindex="0"><span class="qv-cham" data-tt="' + a('kanbantrangthaiid') + '" title="' + qvA(a('tt')) + '"></span><span class="qv-chinh"><b>' + htmlEncode(a('ten')) + '</b><small>' + htmlEncode([a('loai'), a('project')].filter(Boolean).join(', ')) + '</small></span>' +
            '<span class="qv-nguoi">' + (a('nguoi') ? '<span class="qv-ai">' + htmlEncode(qvChu(a('nguoi'))) + '</span>' + htmlEncode(a('nguoi')) : 'Chưa giao') + '</span><span class="qv-ngay' + ($c.hasClass('is-overdue') ? ' is-xau' : '') + '">' + (qvNgay(han) || 'Chưa có hạn') + '</span><span class="qv-tt"><span class="ln-st" data-t="' + (a('needapprove') === 'true' ? 'warn' : $c.hasClass('is-overdue') ? 'bad' : a('kanbantrangthaiid') === '6' ? 'ok' : '') + '">' + htmlEncode(a('needapprove') === 'true' ? 'Chờ duyệt' : a('tt')) + '</span>' + (td && td !== '0' ? '<small>' + td + '%</small>' : '') + '</span><span class="qcv-card-actions">' + (nut.length ? nut[0].outerHTML : '') + '</span></div>';
    }
    function qvNhom(viewId, $c) {
        const s = qvS(viewId), a = function (k) { return $c.attr('data-' + k) || ''; };
        if (s.xem === 'nay') {
            const h = parseBoardDate(a('duedate')), n = new Date(); n.setHours(0, 0, 0, 0);
            const con = h ? Math.round((h - n) / 864e5) : null;
            if (a('needapprove') === 'true') return ['1', 'Chờ duyệt'];
            if ($c.hasClass('is-overdue') || con !== null && con < 0) return ['2', 'Quá hạn'];
            if (con === 0) return ['3', 'Đến hạn hôm nay'];
            if (['3', '4', '5'].indexOf(a('kanbantrangthaiid')) >= 0) return ['4', 'Đang làm'];
            if (con !== null && con <= 7) return ['5', 'Đến hạn trong 7 ngày'];
            return con === null ? ['7', 'Chưa có hạn'] : ['6', 'Sau 7 ngày'];
        }
        if (s.nhom === 'da') return ['a' + a('project'), a('project') || 'Chưa có dự án'];
        if (s.nhom === 'nguoi') return ['a' + (a('nguoi') || 'zzz'), a('nguoi') || 'Chưa giao'];
        return ['c' + ('0' + $c.closest('.qv-col').index()).slice(-2), $c.closest('.qv-col').attr('data-ten') || ''];
    }
    /* 03/12/2026 — GOM NHÓM BẢNG KANBAN = LÀN NGANG (swimlane, như Jira «Swimlanes» / ClickUp «Group by» trên Board)
       Không dựng lại cột: trong mỗi cột thẻ được xếp theo làn, mỗi làn mở đầu bằng thanh tên làn (không phải .qcv-card → kéo thả bỏ qua),
       thanh cùng làn ở mọi cột được căn thẳng hàng → nhìn thành một hàng ngang. Kéo thẻ sang cột khác vẫn đổi trạng thái như cũ.
       Số trên thanh = thẻ đang nạp & khớp lọc (máy chủ trả 50 thẻ/cột, «Xem thêm» nạp tiếp). */
    const QV_HAN = ['Quá hạn', 'Hôm nay', 'Ngày mai', 'Trong 7 ngày', 'Sau này', 'Không hạn', 'Đã xong'];
    function qvLanKhoa(s, $c) {
        const a = function (k) { return String($c.attr('data-' + k) || '').trim(); };
        if (s.lan === 'da') return a('project') ? ['a' + a('project'), a('project')] : ['z', 'Chưa có dự án'];
        if (s.lan === 'nguoi') return a('nguoi') ? ['a' + a('nguoi'), a('nguoi')] : ['z', 'Chưa giao'];
        if (s.lan === 'loai') return a('loai') ? ['a' + a('loai'), a('loai')] : ['z', 'Khác'];
        let b;   // Hạn: cùng mốc với Phân việc / Xử lý công việc
        if (a('kanbantrangthaiid') === '6') b = 6;
        else {
            const h = parseBoardDate(a('duedate')), n = new Date(); n.setHours(0, 0, 0, 0);
            if (!h) b = $c.hasClass('is-overdue') ? 0 : 5;
            else { const con = Math.round((new Date(h.getFullYear(), h.getMonth(), h.getDate()) - n) / 864e5); b = con < 0 || $c.hasClass('is-overdue') ? 0 : con === 0 ? 1 : con === 1 ? 2 : con <= 7 ? 3 : 4; }
        }
        return [String(b), QV_HAN[b]];
    }
    function qvLan(viewId) {
        if (!qvCo(viewId)) return;
        const s = qvS(viewId), w = getBoardWrap(viewId), bat = s.xem === 'bang' && !!s.lan;
        w.find('.qv-lan').remove(); w.find('.qv-the').removeClass('qv-lan-an');
        w.toggleClass('qv-co-lan', bat);
        if (!bat) return;
        const lan = {};
        w.find('.qv-the').each(function () { const n = qvLanKhoa(s, $(this)); this.__lan = n[0]; const l = lan[n[0]] || (lan[n[0]] = { ten: n[1], n: 0 }); if (!this.classList.contains('qcv-dashboard-hidden')) l.n++; });
        const khoa = Object.keys(lan).filter(function (k) { return lan[k].n; }).sort(function (x, y) { return x.localeCompare(y, 'vi', { numeric: true }); }), vt = {};
        khoa.forEach(function (k, i) { vt[k] = i; });
        w.find('.qv-than').each(function () {
            const the = $(this).children('.qv-the').get(), f = document.createDocumentFragment();
            the.forEach(function (el, i) { el.__i = i; });
            khoa.forEach(function (k) {
                const ds = the.filter(function (el) { return el.__lan === k; }), hien = ds.filter(function (el) { return !el.classList.contains('qcv-dashboard-hidden'); }).length, dong = !!s.dongLan[k];
                const d = document.createElement('div');
                d.className = 'qv-lan no-drag' + (hien ? '' : ' is-rong') + (dong ? ' is-dong' : ''); d.setAttribute('data-k', k);
                d.innerHTML = '<button type="button" data-qv-lanbat aria-expanded="' + !dong + '" title="' + (dong ? 'Mở' : 'Thu') + ' làn ' + qvA(lan[k].ten) + ' ở mọi cột"><i class="fas fa-chevron-' + (dong ? 'right' : 'down') + '" aria-hidden="true"></i><b>' + htmlEncode(lan[k].ten) + '</b><em>' + hien + '</em></button>';
                f.appendChild(d);
                ds.forEach(function (el) { if (dong) el.classList.add('qv-lan-an'); f.appendChild(el); });
            });
            the.forEach(function (el) { if (vt[el.__lan] === undefined) f.appendChild(el); });   // làn chỉ còn thẻ bị lọc ẩn
            this.insertBefore(f, this.firstChild);
        });
        qvLanCanh(viewId);
    }
    // Căn thanh cùng làn ngang hàng ở mọi cột đang mở (bỏ qua khi chỉ hiện 1 cột — điện thoại)
    function qvLanCanh(viewId) {
        const w = getBoardWrap(viewId); if (!w.hasClass('qv-co-lan')) return;
        const tat = w.find('.qv-lan').css('margin-top', ''), cot = w.find('.qv-col').filter(function () { return this.offsetParent && $(this).find('.qv-than').is(':visible'); });
        if (cot.length < 2) return;
        const thu = []; tat.each(function () { const k = this.getAttribute('data-k'); if (thu.indexOf(k) < 0) thu.push(k); });
        thu.forEach(function (k) {
            const ds = tat.filter(function () { return this.getAttribute('data-k') === k && this.offsetParent; }); if (ds.length < 2) return;
            const top = ds.map(function () { return this.getBoundingClientRect().top; }).get(), max = Math.max.apply(null, top);
            ds.each(function (i) { if (max - top[i] > 0.5) this.style.marginTop = (max - top[i] + (parseFloat(getComputedStyle(this).marginTop) || 0)) + 'px'; });
        });
    }
    $(window).off('resize.qvlan').on('resize.qvlan', function () { clearTimeout(window.__qvLanT); window.__qvLanT = setTimeout(function () { if (state.currentViewId) qvLanCanh(state.currentViewId); }, 150); });
    function qvVe(viewId) {
        if (!qvCo(viewId)) return;
        const root = getViewRoot(viewId), s = qvS(viewId), bang = s.xem === 'bang', khac = root.find('[data-qv-khac]'), loc = qvLoc(viewId);
        root.find('[data-qv-xem]').each(function () { this.setAttribute('aria-pressed', String(this.getAttribute('data-qv-xem') === s.xem)); });
        root.find('[data-qv-ai]').each(function () { this.setAttribute('aria-pressed', String(this.getAttribute('data-qv-ai') === s.ai)); });
        root.find('[data-qv-chip]').toggleClass('d-none', !loc.length).html(loc.map(function (x) { return '<button type="button" data-qv-bo="' + x[0] + '" title="Bỏ lọc này">' + htmlEncode(x[1]) + '<i class="fas fa-times" aria-hidden="true"></i></button>'; }).join(''));
        root.find('[data-qv-solo]').text(loc.length).toggleClass('d-none', !loc.length);
        getBoardWrap(viewId).toggleClass('d-none', !bang); khac.toggleClass('d-none', bang);
        qvDem(viewId); qvCot(viewId);
        root.find('[data-qv-lanbox]').toggleClass('d-none', !bang).find('[data-qv-lan]').val(s.lan || '');
        qvLan(viewId);
        if (bang) return;
        const g = {}; getBoardWrap(viewId).find('.qv-the:not(.qcv-dashboard-hidden)').each(function () { const $c = $(this); if (s.xem === 'nay' && $c.attr('data-kanbantrangthaiid') === '6') return; const n = qvNhom(viewId, $c); (g[n[0]] = g[n[0]] || { ten: n[1], ds: [] }).ds.push($c); });
        const khoa = Object.keys(g).sort(function (a, b) { return a.localeCompare(b, 'vi'); });
        khac.html((s.xem === 'ds' ? '<div class="qv-nhomthanh"><label>Nhóm theo <select class="form-control" data-qv-nhom><option value="tt">Trạng thái</option><option value="da">Dự án</option><option value="nguoi">Người thực hiện</option></select></label></div>' : '') +
            (khoa.length ? khoa.map(function (k) { const dong = s.dongNhom[s.xem + k]; return '<section class="qv-nhom" data-k="' + qvA(k) + '"><button type="button" data-qv-dongnhom="' + qvA(s.xem + k) + '" aria-expanded="' + !dong + '"><i class="fas fa-chevron-' + (dong ? 'right' : 'down') + '" aria-hidden="true"></i><b>' + htmlEncode(g[k].ten) + '</b><em>' + g[k].ds.length + '</em></button>' + (dong ? '' : '<div>' + g[k].ds.map(qvDongHtml).join('') + '</div>') + '</section>'; }).join('') : '<p class="ln-trong">' + (s.xem === 'nay' ? 'Không có việc nào cần làm' : 'Không có công việc phù hợp') + '</p>'));
        khac.find('[data-qv-nhom]').val(s.nhom);
    }
    // Khung chi tiết: đủ thông tin, mọi thao tác, các thẻ cùng một việc
    function qvMo(viewId, $c) {
        if (!$c || !$c.length) return;
        const root = getViewRoot(viewId), k = root.find('[data-qv-ct]'), a = function (x) { return $c.attr('data-' + x) || ''; }, r = a('root');
        const lien = r ? getBoardWrap(viewId).find('.qv-the').filter(function () { return $(this).attr('data-root') === r && $(this).attr('data-i') !== a('i'); }) : $();
        root.find('.qv-the, .qv-dong').removeClass('is-chon'); root.find('[data-i="' + a('i') + '"]').addClass('is-chon');
        k.html('<header><span class="qv-loai">' + htmlEncode(a('loai')) + '</span><span class="ln-st" data-t="' + ($c.hasClass('is-overdue') ? 'bad' : a('kanbantrangthaiid') === '6' ? 'ok' : 'warn') + '">' + htmlEncode(a('tt')) + '</span><button type="button" class="nh-x" data-qv-dong title="Đóng" aria-label="Đóng"><i class="fas fa-times" aria-hidden="true"></i></button></header><h2>' + htmlEncode(a('ten')) + '</h2>' + (a('td') ? '<div class="qv-td"><u style="width:' + a('td') + '%"></u></div>' : '') +
            '<div class="qv-ct-nut" data-i="' + a('i') + '"><button type="button" class="btn btn-sm btn-primary" data-qv-sua><i class="fas fa-pen mr-1" aria-hidden="true"></i>Mở để sửa</button>' + (a('id') ? '<button type="button" class="btn btn-sm btn-light border" data-qv-cay="' + qvA(r || a('id')) + '"><i class="fas fa-sitemap mr-1" aria-hidden="true"></i>Luân chuyển</button><button type="button" class="btn btn-sm btn-light border" data-sb-nhan="VIEC" data-id="' + qvA(r || a('id')) + '"><i class="fas fa-comment-dots mr-1" aria-hidden="true"></i>Nhắn tin</button><button type="button" class="btn btn-sm btn-light border" data-sb-tep="VIEC" data-id="' + qvA(r || a('id')) + '" data-ten="' + qvA(a('ten')) + '"><i class="fas fa-paperclip mr-1" aria-hidden="true"></i>Tệp</button>' : '') + '</div><div class="qcv-card-actions">' + ($c.find('.qcv-card-actions').html() || '') + '</div><dl>' + ($c.find('.qcv-card-extra dl').html() || '') + '</dl>' +
            (lien.length ? '<h3>Cùng công việc (' + lien.length + ')</h3><div class="qv-lien">' + lien.map(function () { const x = $(this); return '<button type="button" data-qv-lien="' + x.attr('data-i') + '"><span class="qv-cham" data-tt="' + x.attr('data-kanbantrangthaiid') + '"></span><span><b>' + htmlEncode(x.attr('data-ten')) + '</b><small>' + htmlEncode([x.attr('data-loai'), x.attr('data-tt'), x.attr('data-nguoi')].filter(Boolean).join(', ')) + '</small></span></button>'; }).get().join('') + '</div>' : '')).removeClass('d-none').scrollTop(0);
        root.addClass('co-ct');
    }
    function qvDong(viewId) { const root = getViewRoot(viewId); root.removeClass('co-ct').find('[data-qv-ct]').addClass('d-none').empty(); root.find('.is-chon:not(.qv-col)').removeClass('is-chon'); }

    /* =========================
       INIT
       ========================= */
    function init(viewId, options) {
        state.currentViewId = viewId;
        if (options?.controllerUrl) state.currentControllerUrl = options.controllerUrl;
        if (options?.boardUrl) state.currentBoardUrl = options.boardUrl;
        if (options?.userDropdownUrl) state.userDropdownUrl = options.userDropdownUrl;
        if (options?.currentUser) {
            state.currentUser = {
                userId: options.currentUser.userId ? String(options.currentUser.userId).trim() : null,
                userName: options.currentUser.userName ? String(options.currentUser.userName).trim() : null,
                isTruongPhong: toBool(options.currentUser.isTruongPhong),
                isCEO: toBool(options.currentUser.isCEO)
            };
        } else {
            state.currentUser = getCurrentUserFromDom();
        }
        bindCopyTextEvents();
        initToolbarFilters(viewId);
        bindToolbarEvents(viewId);
        bindDashboardEvents(viewId);
        restoreInsightsState(viewId);
        bindCompactWorkspace(viewId);
        qvKhoiDong(viewId);
        reloadBoard(viewId);
    }
    return {
        init: init,
        reloadBoard: reloadBoard,
        toggleInsights: toggleInsights,
        onFilterChange: onFilterChange,
        openPopupCongViec: openPopupCongViec,
        SuaViecChinh: SuaViecChinh,
        SuaViecChiTiet: SuaViecChiTiet,
        openPopupCongViecEdit: openPopupCongViecEdit,
        openPopupChiTiet: openPopupChiTiet,
        openPopupLoi: openPopupLoi,
        DuyetViecChiTiet: DuyetViecChiTiet,
        BaoCaoKetQuaTest: BaoCaoKetQuaTest,
        XoaViecChiTiet: XoaViecChiTiet,
        TraLoiTest: TraLoiTest,
        XacNhanNhanh: XacNhanNhanh,
        KetThucCongViec: KetThucCongViec,
        openPopupPassTest: openPopupPassTest,
        openPopupGuiTest: openPopupGuiTest,
        openPopupGiaoViec: openPopupGiaoViec,
        MoLaiCongViec: MoLaiCongViec,
        HoanThanhViecChinh: HoanThanhViecChinh,
        openPopupBatDauCongViec: openPopupBatDauCongViec,
        openPopupChuyenNguoiTest: openPopupChuyenNguoiTest,
        openPopupBaoCaoTestLoi: openPopupBaoCaoTestLoi,
        openPopupChuyenNguoi: openPopupChuyenNguoi,
        XoaViecChinh: XoaViecChinh,
        capNhatFix: capNhatFix,
        saveFix: saveFix,
        GuiLaiTest: GuiLaiTest,
        openTree: openTree,
        filterByCongViecCha: filterByCongViecCha,
        clearCongViecFilter: clearCongViecFilter,
        highlightRelatedCards: function (rootId) {
            highlightRelatedCards(state.currentViewId, rootId);
        },
        clearHighlightRelatedCards: function () {
            clearHighlightRelatedCards(state.currentViewId);
        },
        focusRoot: function (rootId) {
            setRootId(rootId);
            applyRootFocus(state.currentViewId, rootId);
            applyNeedApproveFilter(state.currentViewId);
        },
        clearRootFocus: function () {
            clearRootId();
            applyRootFocus(state.currentViewId, null);
            applyNeedApproveFilter(state.currentViewId);
        },
        toggleOnlyNeedApprove: function () {
            state.ui.onlyNeedApprove = !state.ui.onlyNeedApprove;
            applyNeedApproveFilter(state.currentViewId);
        }
    };
})();

/* 06/12/2026 — CHÚ THÍCH NÚT (tooltip) màn Kanban / Công việc (.qv): di chuột / Tab tới hiện sau 0,3s, điện thoại giữ nút 0,5s.
   Lấy title / aria-label sẵn có; nút chưa có thì tra bảng dưới. Tạm gỡ title khi đang hiện để không ra thêm tooltip mặc định của trình duyệt.
   Cùng kiểu với màn Xử lý công việc (sb-xulycongviec.js). CSS tự nạp ở đây (CSS Kanban nằm trong theme.css — không sửa tệp đó). */
(function ($) {
    'use strict';
    if (!$ || window.__qvTip) return; window.__qvTip = 1;
    var GOC = '.qv';
    var CHU_THICH = [
        ['[data-qv=them]', 'Tạo công việc mới'],
        ['[data-qv=xoaloc]', 'Bỏ mọi điều kiện lọc'],
        ['[data-qv-xem=nay]', 'Xem việc cần làm ngay của tôi'],
        ['[data-qv-xem=bang]', 'Xem dạng bảng Kanban theo trạng thái'],
        ['[data-qv-xem=ds]', 'Xem dạng danh sách'],
        ['[data-qv-ai=toi]', 'Chỉ việc tôi thực hiện'],
        ['[data-qv-ai=kiem]', 'Chỉ việc tôi kiểm tra'],
        ['[data-qv-ai=phu]', 'Chỉ việc tôi phụ trách'],
        ["[data-qv-ai='']", 'Việc của mọi người tôi được xem'],
        ['[data-qcv-filter=all]', 'Hiện mọi việc'],
        ['[data-qcv-filter=overdue]', 'Chỉ việc đã quá hạn'],
        ['[data-qcv-filter=dueSoon]', 'Chỉ việc đến hạn trong 7 ngày tới'],
        ['[data-qcv-filter=approve]', 'Chỉ việc đang chờ duyệt'],
        ['[data-qv-chot]', 'Xem cột trạng thái này'],
        ['[data-qv-dongnhom]', 'Thu gọn / mở nhóm'],
        ['[data-qv-lien]', 'Xem việc liên quan này'],
        ['[data-qv-sua]', 'Mở cửa sổ sửa công việc'],
        ['[data-action=edit-main]', 'Sửa công việc'],
        ['[data-action=edit-detail]', 'Sửa việc chi tiết'],
        ['[data-action=add-detail]', 'Thêm việc chi tiết'],
        ['[data-action=add-test]', 'Thêm nội dung kiểm thử / báo lỗi'],
        ['[data-action=move-test-main]', 'Chuyển sang chờ kiểm tra'],
        ['[data-action=move-test-detail]', 'Chuyển người kiểm thử'],
        ['[data-action=move-confirm-main]', 'Chuyển sang hoàn thành'],
        ['[data-action=move-confirm-detail]', 'Hoàn thành việc chi tiết'],
        ['[data-action=approve-detail]', 'Duyệt việc chi tiết'],
        ['[data-action=quick-confirm]', 'Xác nhận nhanh việc này'],
        ['[data-action=finish-main]', 'Kết thúc công việc'],
        ['[data-action=delete-main]', 'Xoá công việc'],
        ['[data-action=delete-detail]', 'Xoá việc chi tiết'],
        ['[data-action=report-test]', 'Báo cáo kết quả kiểm thử']
    ];
    if (!document.getElementById('qvTipCss')) $('head').append('<style id="qvTipCss">' +
        '.qv-tip{position:fixed;z-index:20050;max-width:min(300px,calc(100vw - 16px));padding:6px 10px;border-radius:8px;background:var(--text-title-color,#1f2937);color:#fff;font-size:12.5px;line-height:1.4;font-weight:500;box-shadow:0 6px 18px rgba(0,0,0,.18);pointer-events:none;white-space:normal;animation:qvTip .12s ease-out}' +
        '.qv-tip[hidden]{display:none}@keyframes qvTip{from{opacity:0;transform:translateY(3px)}to{opacity:1;transform:none}}' +
        '@media (prefers-reduced-motion:reduce){.qv-tip{animation:none}}</style>');
    var $tip = null, tipEl = null, hen = 0, giu = 0;
    function chu(el) {
        var t = el.getAttribute('data-tip-goc') || el.getAttribute('title') || '';
        if (!t) for (var i = 0; i < CHU_THICH.length; i++) if (el.matches(CHU_THICH[i][0])) { t = CHU_THICH[i][1]; break; }
        if (!t && !(el.innerText || '').trim()) t = el.getAttribute('aria-label') || '';   // nút chỉ biểu tượng
        return t;
    }
    function an() {
        clearTimeout(hen); if ($tip) $tip.prop('hidden', true);
        if (tipEl && tipEl.hasAttribute('data-tip-goc')) { tipEl.setAttribute('title', tipEl.getAttribute('data-tip-goc')); tipEl.removeAttribute('data-tip-goc'); }
        tipEl = null;
    }
    function hien(el, cho) {
        if (tipEl === el) return; an(); var t = chu(el); if (!t) return;
        if (!$tip) $tip = $('<div class="qv-tip" role="tooltip" hidden></div>').appendTo('body');
        tipEl = el; if (el.hasAttribute('title')) { el.setAttribute('data-tip-goc', el.getAttribute('title')); el.removeAttribute('title'); }
        hen = setTimeout(function () {
            if (tipEl !== el || !document.body.contains(el)) return;
            $tip.text(t).prop('hidden', false);
            var r = el.getBoundingClientRect(), w = $tip[0].offsetWidth, h = $tip[0].offsetHeight;
            var x = Math.max(8, Math.min(window.innerWidth - w - 8, r.left + r.width / 2 - w / 2)), y = r.top - h - 8;
            $tip.css({ left: x, top: y < 8 ? r.bottom + 8 : y });
        }, cho);
    }
    var NUT = 'button, a.btn, [role=button], [data-action]';
    $(document).on('mouseover.qvtip', NUT, function (e) {
        if (e.qvTip) return; e.qvTip = 1;
        if (!$(this).closest(GOC).length || (e.originalEvent && e.originalEvent.sourceCapabilities && e.originalEvent.sourceCapabilities.firesTouchEvents)) return;
        hien(this, 300);
    })
        .on('mouseout.qvtip', NUT, function (e) { if (tipEl === this && !$.contains(this, e.relatedTarget)) an(); })
        .on('focusin.qvtip', NUT, function () { if ($(this).closest(GOC).length && this.matches(':focus-visible')) hien(this, 300); })
        .on('focusout.qvtip mousedown.qvtip keydown.qvtip dragstart.qvtip', function () { if (tipEl) an(); })
        .on('touchstart.qvtip', NUT, function () { var el = this; if (!$(el).closest(GOC).length) return; clearTimeout(giu); giu = setTimeout(function () { hien(el, 0); el._qvGiu = 1; setTimeout(an, 2200); }, 500); })
        .on('touchend.qvtip touchmove.qvtip touchcancel.qvtip', NUT, function (e) { clearTimeout(giu); if (this._qvGiu) { this._qvGiu = 0; if (e.type === 'touchend' && e.cancelable) e.preventDefault(); } });
    window.addEventListener('scroll', function () { if (tipEl) an(); }, true);
})(window.jQuery);

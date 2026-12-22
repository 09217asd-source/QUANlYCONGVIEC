(function () {
    window.initReminderDashboard = function () {
        bindReminderFilterChips();
        bindReminderKeyword();
        renderReminderBarChart();
        renderDeadlineHeatmap();
    };

    window.reloadReminderDashboardCurrent = function () {
        const $host = $("#reminderDashboardWrap");
        if ($host.length) {
            loadReminderDashboardPartial("#reminderDashboardWrap");
            return;
        }

        location.reload();
    };

    window.loadReminderDashboardPartial = function (containerSelector) {
        const $container = $(containerSelector);
        if (!$container.length) return;

        $container.html("<div class='rm-loading'>Đang tải dashboard nhắc việc...</div>");

        $.ajax({
            url: "/Reminder/DashboardPartial",
            type: "GET",
            cache: false,
            success: function (html) {
                $container.html(html);
            },
            error: function () {
                $container.html("<div class='rm-loading rm-loading-error'>Không tải được dữ liệu.</div>");
            }
        });
    };

    function bindReminderFilterChips() {
        $(document).off("click.rmChip").on("click.rmChip", ".rm-chip", function () {
            const $this = $(this);
            const filter = ($this.data("filter") || "all").toString();

            $(".rm-chip").removeClass("active");
            $this.addClass("active");

            applyReminderFilters(filter, $("#rmKeyword").val() || "");
        });
    }

    function bindReminderKeyword() {
        $(document).off("input.rmKeyword").on("input.rmKeyword", "#rmKeyword", function () {
            const keyword = ($(this).val() || "").toString().trim().toLowerCase();
            const filter = $(".rm-chip.active").data("filter") || "all";
            applyReminderFilters(filter, keyword);
        });
    }

    function applyReminderFilters(filter, keyword) {
        $(".rm-card").each(function () {
            const $card = $(this);
            const type = ($card.data("type") || "").toString();
            const cardKeyword = ($card.data("keyword") || "").toString();

            let visible = true;

            if (filter !== "all" && type !== filter) {
                visible = false;
            }

            if (visible && keyword.length > 0 && cardKeyword.indexOf(keyword) < 0) {
                visible = false;
            }

            $card.toggle(visible);
        });

        $(".rm-column").each(function () {
            const $column = $(this);
            const visibleCount = $column.find(".rm-card:visible").length;

            $column.find(".rm-column-count").text(visibleCount);

            if (visibleCount === 0) {
                if ($column.find(".rm-empty-temp").length === 0) {
                    $column.find(".rm-column-body").append("<div class='rm-empty rm-empty-temp'>Không có dữ liệu phù hợp</div>");
                }
            } else {
                $column.find(".rm-empty-temp").remove();
            }
        });
    }

    window.renderReminderBarChart = function () {
        if (!$("#reminderBarChart").length) return;
        if (typeof window.reminderChartData === "undefined") return;
        if (!window.kendo || !kendo.dataviz) return;

        $("#reminderBarChart").empty();

        $("#reminderBarChart").kendoChart({
            legend: { visible: false },
            chartArea: { background: "transparent" },
            seriesDefaults: { type: "column", gap: 0.35, spacing: 0.2 },
            series: [{
                field: "soLuong",
                categoryField: "nhom",
                data: window.reminderChartData
            }],
            valueAxis: {
                min: 0,
                line: { visible: false },
                majorGridLines: { visible: true }
            },
            categoryAxis: {
                line: { visible: false },
                majorGridLines: { visible: false }
            },
            tooltip: {
                visible: true,
                template: "#= category #: #= value #"
            }
        });
    };

    window.renderDeadlineHeatmap = function () {
        const $container = $("#deadlineHeatmap");
        if (!$container.length) return;
        if (typeof window.reminderHeatmapData === "undefined") return;

        $container.empty();

        if (!window.reminderHeatmapData || !window.reminderHeatmapData.length) {
            $container.html("<div class='rm-empty'>Không có dữ liệu heatmap.</div>");
            return;
        }

        window.reminderHeatmapData.forEach(function (x) {
            const dt = new Date(x.ngay);
            const dd = ("0" + dt.getDate()).slice(-2);
            const mm = ("0" + (dt.getMonth() + 1)).slice(-2);
            const label = dd + "/" + mm;

            let lv = "lv1";
            if (x.soLuong >= 3) lv = "lv2";
            if (x.soLuong >= 6) lv = "lv3";
            if (x.soLuong >= 10) lv = "lv4";

            $container.append(`
                <div class="rm-heat-cell ${lv}" title="${label}: ${x.soLuong} việc">
                    <div class="rm-heat-day">${label}</div>
                    <div class="rm-heat-num">${x.soLuong}</div>
                </div>
            `);
        });
    };

    window.openTask = function (id) {
        window.location.href = "/QuanLyCongViec/Index?congViecId=" + id;
    };

    // 10/12/2026: 3 nút trên thẻ nhắc việc gọi /Reminder/* (không có controller Reminder → 404) → đổi sang action sẵn có của QuanLyCongViecController.
    window.togglePin = function (congViecId, el) {
        $.post("/QuanLyCongViec/TogglePin", { congViecId: congViecId }, function (res) {
            if (!res || !res.success) return;

            const $icon = $(el).find("i");
            const $card = $(el).closest(".rm-card");

            if (res.pinned === true) {
                $icon.removeClass("far").addClass("fas");
                $card.addClass("is-pinned");

                if ($card.find(".rm-tag.pin").length === 0) {
                    $card.find(".rm-card-tags").append("<span class='rm-tag pin'>Ghim</span>");
                }
            } else {
                $icon.removeClass("fas").addClass("far");
                $card.removeClass("is-pinned");
                $card.find(".rm-tag.pin").remove();
            }
        });
    };

    window.markRead = function (congViecId) {
        $.post("/QuanLyCongViec/MarkRead", { congViecId: congViecId }, function (res) {
            if (res && res.success) {
                if (window.kendo && kendo.alert) {
                    kendo.alert("Đã đánh dấu đã đọc.");
                }
            }
        });
    };

    window.snoozeTask = function (congViecId, loaiNhac, soPhut) {
        $.post("/QuanLyCongViec/Snooze",
            { congViecId: congViecId, loaiNhac: loaiNhac, soPhut: soPhut },
            function (res) {
                if (res && res.success) {
                    if (window.kendo && kendo.alert) {
                        kendo.alert("Đã hoãn nhắc việc.");
                    }

                    const $card = $(".rm-card[data-id='" + congViecId + "']");
                    $card.fadeOut(180, function () {
                        $(this).remove();
                    });
                }
            });
    };
})();
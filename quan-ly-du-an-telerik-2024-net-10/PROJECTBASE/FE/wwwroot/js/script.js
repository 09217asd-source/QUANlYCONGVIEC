
// ===== Gọi lại theo trạng thái đã lưu khi load trang =====


function setInputGroupProperties() {
    $(".input-group").each(function() {
        const $inputGroup = $(this);
        const $parent = $inputGroup.closest("div");
    });
}

function adjustGridWidth() {
    const $grid = $("#gridData"); // Thay thế "gridData" bằng ID của grid của bạn
    const $headerWrap = $grid.find(".k-grid-header-wrap");
    const $lockedContent = $grid.find(".k-grid-content-locked");
    const $content = $grid.find(".k-grid-content");

    // Kiểm tra nếu grid và k-grid-content-locked tồn tại
    if ($lockedContent.length > 0) {
        $lockedContent.addClass("k-grid-content-them");
        $headerWrap.addClass("k-grid-content-them");
    } else {}
}


function removeRowAndColClassFromToolbar() {
    const toolbar = document.querySelector(".k-toolbar.k-grid-toolbar");

    if (toolbar) {
        const elementsWithRowOrCol = toolbar.querySelectorAll(
            '.row, [class^="col-"]'
        );

        // Loại bỏ các lớp .row và .col-* khỏi phần tử
        elementsWithRowOrCol.forEach((element) => {
            // Loại bỏ lớp .row
            element.classList.remove("row");

            // Loại bỏ các lớp bắt đầu bằng col- (col-md, col-lg, ...)
            const colClasses = Array.from(element.classList).filter((className) =>
                className.startsWith("col-")
            );
            colClasses.forEach((colClass) => {
                element.classList.remove(colClass);
            });

            // Tìm div là cha trực tiếp của button hoặc input-group
            const parentDiv = element.closest("div"); // Tìm div cha gần nhất của element
            if (parentDiv) {
                // Kiểm tra nếu phần tử cha chứa .input-group hoặc .btn
                const buttonOrInputGroup =
                    parentDiv.querySelector(".btn, .input-group"); // Tìm button hoặc input-group trong phần tử cha
                if (buttonOrInputGroup) {
                    // Thêm lớp d-flex và d-flex-nowrap cho div cha
                    parentDiv.classList.add("d-flex");
                    parentDiv.classList.add("d-flex-nowrap");
                }
            }
        });
    } else {}
}

function moveSinhNhatContent() {
    const $sinhNhatContent = $("#sinhNhatContent");

    // Kiểm tra xem #sinhNhatContent có tồn tại không
    if ($sinhNhatContent.length > 0) {
        const $sectionInfo = $(".section-info");

        // Kiểm tra nếu phần tử .section-info tồn tại
        if ($sectionInfo.length > 0) {
            // Di chuyển #sinhNhatContent vào .section-info
            $sinhNhatContent.appendTo($sectionInfo);
        } else {}
    } else {}
}

function checkAndAddClassToGrid(gridId) {
    // Lấy phần tử Kendo Grid bằng ID
    var grid = $("#" + gridId);

    // Kiểm tra nếu phần tử đó là một Kendo Grid đã được khởi tạo
    if (grid.length > 0 && grid.data("kendoGrid")) {
        // Tìm phần tử có lớp .k-grid-content-locked
        var lockedContent = $(".k-grid-content-locked");
        var header = $(".k-grid-header");
        // Kiểm tra nếu tìm thấy .k-grid-content-locked
        if (lockedContent.length > 0) {
            // Tìm phần tử có lớp .k-grid-content
            var content = $(".k-grid-content");

            // Nếu tìm thấy .k-grid-content, thêm lớp .k-grid-content-lock
            if (content.length > 0) {
                if (content.css("overflow-y") === "hidden") {
                    content.css("overflow-y", "");
                }

                // Sau đó set lại overflow-y: auto
                content.css("overflow-y", "auto");
                content.addClass("k-grid-content-lock");
                lockedContent.addClass("k-grid-content-lock");
            }
        } else {
            // Nếu không có lớp .k-grid-content-locked, thêm lớp .k-grid-content-khong-lock
            var content = $(".k-grid-content");

            if (content.length > 0) {
                content.addClass("k-grid-content-khong-lock");
                lockedContent.addClass("k-grid-content-khong-lock");
            }
        }
    } else {}
}

function hideHeadersInContentHeader() {
    // Kiểm tra điều kiện kích thước màn hình
    const isSmallScreen = window.innerWidth < 1133 || window.innerHeight < 668;

    // Nếu chiều rộng màn hình nhỏ hơn 1133px hoặc chiều cao nhỏ hơn 668px
    if (isSmallScreen) {
        // Kiểm tra xem phần tử .content-header có tồn tại không
        const $contentHeader = $(".content-header");

        // Nếu .content-header tồn tại
        if ($contentHeader.length > 0) {
            // Tìm các thẻ h1, h2, h3, h4, h5, h6 trong .content-header
            const $headers = $contentHeader.find("h1, h2, h3, h4, h5, h6");

            // Nếu tìm thấy bất kỳ thẻ nào
            if ($headers.length > 0) {
                // Ẩn các thẻ tiêu đề
                $headers.hide();
            } else {}
        } else {}
    } else {}
}



function moveHeadersToSectionHeader() {
    const $contentHeader = $(".content-header");
    setTimeout(function() {
        var titleElement = document.querySelector('.header-title');


        var breadcrumbLi = document.querySelector('li.add-breadcum');

        if (titleElement) {
            breadcrumbLi.innerHTML = '';
            breadcrumbLi.appendChild(titleElement);
        } else {
            // Nếu .content-header tồn tại
            if ($contentHeader.length > 0) {
                const $headers = $contentHeader.find("h1, h2, h3, h4, h5, h6");

                if ($headers.length > 0) {
                    const $sectionHeader = $("div.section-header");

                    // Nếu .section-header tồn tại, di chuyển các thẻ vào đó
                    if ($sectionHeader.length > 0) {
                        $headers.appendTo($sectionHeader);
                    } else {}
                } else {}
            } else {}
        }
    }, 500);
}

function updatePagerLabel() {
    // [04/12/2026] Chỉ đổi CHỮ sau ô số trang («tổng N» / « / N» trên điện thoại). Trước đây ghi lại innerHTML → ô nhập bị tạo lại:
    // mất số trang đang xem (ô trống) và Kendo không còn bắt sự kiện của ô mới (gõ số trang không chuyển trang).
    const isMobile = window.innerWidth < 991;
    document.querySelectorAll(".k-pager-input.k-label").forEach(function(el) {
        const input = el.querySelector("input");
        if (!input) return;
        let node = input.nextSibling;
        while (node && node.nodeType !== 3) node = node.nextSibling;
        if (!node) return;
        const m = /^([^0-9]*)(\d+)/.exec(node.nodeValue);
        if (!m) return;
        const moi = (isMobile ? " / " : " tổng ") + m[2] + node.nodeValue.slice(m[0].length);
        if (node.nodeValue !== moi) node.nodeValue = moi;
    });
}



function copyImageToNavLink() {
    const $navLink = $("nav.main-header").find(
        'ul li a.nav-link[data-toggle="dropdown"][href="#"]'
    );

    if ($navLink.length > 0) {
        // Tìm phần tử div.media trong main-header
        const $mediaDiv = $("nav.main-header").find("div.media");

        // Kiểm tra nếu div.media tồn tại
        if ($mediaDiv.length > 0) {
            // Tìm phần tử img với class 'img-circle' trong div.media
            const $img = $mediaDiv.find("img.img-circle");

            // Kiểm tra nếu img.img-circle tồn tại
            if ($img.length > 0) {
                // Xóa nội dung cũ của <a>
                $navLink.empty();

                // Sao chép phần tử img vào trong <a class="nav-link" data-toggle="dropdown" href="#">
                $navLink.append($img.clone()); // Dùng .clone() để sao chép img mà không làm mất ảnh gốc
            } else {}
        } else {}
    } else {}
}

function getTotalErrorsForToday() {
    const errors = JSON.parse(localStorage.getItem("error-hinova")) || []; // Lấy danh sách lỗi từ localStorage

    // Lấy ngày giờ hiện tại theo giờ Việt Nam (UTC+7)
    const now = new Date();
    const vietnamTime = new Date(now.getTime() + 7 * 60 * 60 * 1000); // Thêm 7 giờ cho giờ Việt Nam
    const today = vietnamTime.toISOString().slice(0, 10); // Lấy ngày hôm nay theo định dạng yyyy-mm-dd

    // Lọc các lỗi trong ngày hôm nay
    const todayErrors = errors.filter(
        (error) => error.timestamp.slice(0, 10) === today
    );

    // Trả về tổng số lỗi trong ngày
    return todayErrors.length;
}

function addErrorButtonToFooter() {
    const totalErrors = getTotalErrorsForToday(); // Lấy tổng số lỗi trong ngày

    // Kiểm tra nếu tổng số lỗi lớn hơn 0
    if (totalErrors > 0) {
        const footer = document.querySelector(".section-footer-right"); // Tìm div.section-footer-right

        if (footer) {
            // Tạo phần tử <a> với tổng số lỗi
            const errorButton = document.createElement("a");
            errorButton.classList.add("btn", "btn-warning");
            errorButton.setAttribute("onclick", "showMessagesPopup()"); // Gọi hàm showMessagesPopup khi nhấn
            errorButton.innerHTML = `<i class="fas fa-exclamation-triangle">${totalErrors}</i> `;

            // Thêm phần tử vào cuối div.section-footer-right
            footer.appendChild(errorButton);
        }
    }
}

document.addEventListener("DOMContentLoaded", function() {
    let originalPositions = [];

    // Function to move widgets and input groups to the section-info-container
    function moveWidgets() {
        const thongBaoWidget = $("#ThongBaoGiaoThanSoFilter").data("kendoTextBox");
        const bienSoWidget = $("#BienSoXeFilter").data("kendoTextBox");
        const $sectionInfoContainer = document.querySelector(
            ".section-info-container"
        );

        if ($sectionInfoContainer) {
            // Clear the container before adding new elements
            $sectionInfoContainer.innerHTML = "";

            // Add div.container and div.row to .section-info-container
            const $container = document.createElement("div");
            $container.classList.add("container");

            const $row = document.createElement("div");
            $row.classList.add("row");

            // Add div.row to div.container
            $container.appendChild($row);
            $sectionInfoContainer.appendChild($container);

            let addedElement = false;

            // Store original positions of elements
            originalPositions = [];

            // Move ThongBaoGiaoThanSoFilter widget if it exists
            if (thongBaoWidget) {
                const $thongBaoWidgetElement = $(thongBaoWidget.wrapper);
                originalPositions.push({
                    element: $thongBaoWidgetElement[0],
                    parent: $thongBaoWidgetElement[0].parentElement,
                });

                const $colSm3 = document.createElement("div");
                $colSm3.classList.add("col-sm-3");

                $thongBaoWidgetElement.addClass("form-control space");

                // Move the widget into col-sm-3
                $colSm3.appendChild($thongBaoWidgetElement[0]);
                $row.appendChild($colSm3);
                addedElement = true;
            }

            // Move BienSoXeFilter widget if it exists
            if (bienSoWidget) {
                const $bienSoWidgetElement = $(bienSoWidget.wrapper);
                originalPositions.push({
                    element: $bienSoWidgetElement[0],
                    parent: $bienSoWidgetElement[0].parentElement,
                });

                const $colSm3 = document.createElement("div");
                $colSm3.classList.add("col-sm-3");

                $bienSoWidgetElement.addClass("form-control space");

                // Move the widget into col-sm-3
                $colSm3.appendChild($bienSoWidgetElement[0]);
                $row.appendChild($colSm3);
                addedElement = true;
            }


            const ngayLapPhieuTuNgayWidget = $("#NgayLapPhieu_TuNgayFilter").data(
                "kendoDateTimePicker"
            );

            if (ngayLapPhieuTuNgayWidget) {
                const $NgayLapPhieuTuNgayElement = $(ngayLapPhieuTuNgayWidget.wrapper);
                originalPositions.push({
                    element: $NgayLapPhieuTuNgayElement[0],
                    parent: $NgayLapPhieuTuNgayElement[0].parentElement,
                });

                const $colSm3 = document.createElement("div");
                $colSm3.classList.add("col-sm-3");

                $NgayLapPhieuTuNgayElement.addClass("form-control space");

                // Move the widget into col-sm-3
                $colSm3.appendChild($NgayLapPhieuTuNgayElement[0]);
                $row.appendChild($colSm3);
                addedElement = true;
            }

            // Move button into .section-info-container if it exists
            const $button = document.querySelector(
                "button.btn.btn-danger.btn-square"
            );

            if (
                $button &&
                ($button.onclick.toString().includes("taiLaiDuLieu()") ||
                    $button.innerText.includes("Tra cứu"))
            ) {
                const $colSm2 = document.createElement("div");
                $colSm2.classList.add("col-sm-2");

                $button.classList.add("form-control", "space");
                // Store the button's original position before moving
                originalPositions.push({
                    element: $button,
                    parent: $button.parentElement,
                });

                // Move button into col-sm-2
                $colSm2.appendChild($button);
                $row.appendChild($colSm2);
                addedElement = true;
            }

            // If no elements were added, hide the section container
            if (!addedElement) {
                $sectionInfoContainer.style.display = "none";
            } else {
                $sectionInfoContainer.style.display = "block";
            }
        }
    }

    // Function to restore original positions of the elements
    function restoreOriginalPositions() {
        originalPositions.forEach(function(position) {
            position.parent.appendChild(position.element);
        });
    }

    // Store `moveWidgets` function globally to make it accessible later
    window.moveWidgets = moveWidgets;
    window.restoreOriginalPositions = restoreOriginalPositions;

    function checkAccordion() {
   
    }

    setTimeout(function() {
        checkAccordion();
    }, 200);

    $("#divFilter").on("shown.bs.collapse hidden.bs.collapse", function() {

        const isVisible = $("#divFilter").hasClass("show");
        if (isVisible) {
            restoreOriginalPositions(); // Restore original positions when expanded
        } else {
            moveWidgets(); // Move widgets when collapsed
        }
    });
});

function addIosClassToModalBodyIfExists() {
    const form = document.getElementById("popupWindowModal");
    if (!form) return;

    const modalBody = form.querySelector(".modal-body");
    const modalHeader = form.querySelector(".modal-header");
    const modalFooter = form.querySelector(".modal-footer");

    if (modalBody) {
        modalBody.className = "modal-body";
        const userAgent = navigator.userAgent.toLowerCase();
        const isTouch = navigator.maxTouchPoints > 1;

        if (userAgent.includes("android")) {
            modalBody.classList.add("android");

            if (modalFooter) {
                modalFooter.className = "modal-footer";
                modalFooter.classList.add("android");
            }
            if (modalHeader) {
                modalHeader.className = "modal-header";
                modalHeader.classList.add("android");
            }
        } else if (
            userAgent.includes("ipad") ||
            (userAgent.includes("macintosh") && isTouch)
        ) {
            modalBody.classList.add("iPad");
            if (modalFooter) {
                modalFooter.className = "modal-footer";
                modalFooter.classList.add("iPad");
            }
            if (modalHeader) {
                modalHeader.className = "modal-header";
                modalHeader.classList.add("iPad");
            }
        } else if (/iphone|ipad|ipod/.test(userAgent) && !window.MSStream) {
            modalBody.classList.add("iOs");
            if (modalFooter) {
                modalFooter.className = "modal-footer";
                modalFooter.classList.add("iOs");
            }
            if (modalHeader) {
                modalHeader.className = "modal-header";
                modalHeader.classList.add("iOs");
            }
        } else if (userAgent.includes("windows") && isTouch) {
            modalBody.classList.add("Surface");
            if (modalFooter) {
                modalFooter.className = "modal-footer";
                modalFooter.classList.add("Surface");
            }
            if (modalHeader) {
                modalHeader.className = "modal-header";
                modalHeader.classList.add("Surface");
            }
        } else {
            modalBody.classList.add("window");
            if (modalFooter) {
                modalFooter.className = "modal-footer";
                modalFooter.classList.add("window");
            }
            if (modalHeader) {
                modalHeader.className = "modal-header";
                modalHeader.classList.add("window");
            }
        }
        if (modalFooter) {
            modalFooter.classList.add("container");
        }

        if (modalHeader) {
            modalHeader.classList.add("container");
        }
    }
}

function repositionToolbar(gridId) {
    //nothing
}

function getAccordionHeightIfExists() {
    const cardHeight = $("#accordion").outerHeight() || 0;

    return cardHeight;
}

function getHeightPaddingDetectDevice() {
    const userAgent = navigator.userAgent.toLowerCase();

    if (userAgent.includes("android")) {
        return 191;
    }

    if (/iphone|ipad|ipod/.test(userAgent) && !window.MSStream) {
        return 94;
    }

    return window.innerWidth > 991 ? 154 : 86;
}


function bindGridResize(gridId, adjustHeightFn, repositionToolbarFn) {
    const $grid = $("#" + gridId);
    if ($grid.length === 0) return;

    // Hủy gắn hàm cũ nếu tồn tại
    if (typeof adjustGridHeight !== "undefined") {
        $(window).off("resize", adjustGridHeight);
    }

    // Gắn hàm điều chỉnh chiều cao nếu chưa gắn
    if (typeof adjustHeightFn === "function" && !window["_adjusted_" + gridId]) {
        $(window).on("resize", adjustHeightFn);
        adjustHeightFn();
        window["_adjusted_" + gridId] = true;
    }

    // Gắn hàm reposition toolbar nếu có
    if (typeof repositionToolbarFn === "function") {
        $(window).on("resize", repositionToolbarFn);
        repositionToolbarFn();
    }
}

function dongTatCaAccordion() {
  
}
// ===ket thuc====

function dongTatCaAccordionNeuGridCoDuLieu(gridId) {
    const grid = $("#" + gridId).data("kendoGrid");

    if (!grid) return;

    const data = grid.dataSource.view();
    const hasData = data && data.length > 0;
}

function UpdateMauPhieuNhapXuat() {
    addIosClassToModalBodyIfExists();

    var dialog = $("#popupWindowModal").data("kendoWindow");
    if (!dialog) return;

    const windowWidth = window.innerWidth;
    const windowHeight = window.innerHeight;

    // Nếu màn hình nhỏ thì set fullscreen
    if (windowWidth < 1134 || windowHeight < 886) {
        dialog.setOptions({
            width: windowWidth,
            height: windowHeight,
            position: { top: 0, left: 0 },
        });
    }

    const $content = $("#divPhieuXuatContent");
    if ($content.length > 0) {
        const dialogWidth = dialog.wrapper.width();
        const dialogHeight = dialog.wrapper.height();

        $content.css({
            width: windowWidth < 1134 ? "1134px" : dialogWidth + "px",
            height: windowHeight < 886 ? "886px" : dialogHeight + "px",
        });
    }
}

function triggerFullKendoEvent($kendoBtn) {
    if (!$kendoBtn || $kendoBtn.length === 0) return;

    // Ưu tiên: trigger DOM event (click)
    $kendoBtn.trigger("mousedown");
    $kendoBtn.trigger("mouseup");
    $kendoBtn.trigger("click");

    // Với mobile: thêm pointer/touch event nếu có
    const el = $kendoBtn[0];
    if (window.PointerEvent) {
        el.dispatchEvent(new PointerEvent("pointerdown", { bubbles: true }));
        el.dispatchEvent(new PointerEvent("pointerup", { bubbles: true }));
    }
    if ("ontouchstart" in window || navigator.maxTouchPoints > 0) {
        el.dispatchEvent(
            new TouchEvent("touchstart", {
                bubbles: true,
                touches: [
                    new Touch({
                        identifier: Date.now(),
                        target: el,
                        clientX: 0,
                        clientY: 0,
                    }),
                ],
            })
        );
        el.dispatchEvent(
            new TouchEvent("touchend", { bubbles: true, touches: [] })
        );
    }
}

function moveToolbarToFooter(retry = 5) {
    const $form = $("#frmMauPhieuVanChuyen");
    if ($form.length === 0) {
        if (retry > 0) {
            setTimeout(() => moveToolbarToFooter(retry - 1), 300);
        }
        return;
    }

    // Tìm toolbar Kendo trong form
    const $toolbar = $form.find("div.k-toolbar.k-widget.k-toolbar-resizable");
    if ($toolbar.length === 0) {
        if (retry > 0) {
            setTimeout(() => moveToolbarToFooter(retry - 1), 300);
        }
        return;
    }

    // Tìm modal footer
    const $footer = $form.closest(".k-window-content").find(".modal-footer");
    if ($footer.length === 0) return;

    if ($footer.find("div.k-toolbar[data-role]").length > 0) return;

    $footer.append($toolbar);
    console.log("✅ Đã di chuyển toolbar vào footer.");
}

function tryMoveDownloadToolbarToFooterAndReorder(retry = 5) {
    const form = document.querySelector("form#frmMauPhieuVanChuyen");
    if (!form) {
        if (retry > 0) {
            setTimeout(() => tryMoveDownloadToolbarToFooterAndReorder(retry - 1), 300);
        }
        return;
    }

    const $downloadBtn = $(form).find('a[data-command="DownloadCommand"]');
    if ($downloadBtn.length === 0) {
        if (retry > 0) {
            setTimeout(() => tryMoveDownloadToolbarToFooterAndReorder(retry - 1), 300);
        }
        return;
    }

    const $toolbar = $downloadBtn.closest("div.k-toolbar.k-widget.k-toolbar-resizable");
    if ($toolbar.length === 0) return;

    const $footer = $(form).closest(".k-window-content").find(".modal-footer");
    if ($footer.length === 0) return;

    if (!$.contains($footer[0], $toolbar[0])) {
        $footer.append($toolbar);
    }

    const toolbar = $toolbar[0];

    const downloadBtnElement = toolbar.querySelector('a[data-command="DownloadCommand"]');
    const downloadItem = downloadBtnElement ? downloadBtnElement.parentElement : null;

    const zoomItem = toolbar.querySelector('div[data-command="ZoomCommand"]');

    const canInsert = (child, parent) => child && parent && !child.contains(parent);

    // Di chuyển download lên đầu nếu hợp lệ
    if (canInsert(downloadItem, toolbar)) {
        toolbar.insertBefore(downloadItem, toolbar.firstChild);
    }

    // Di chuyển zoom ngay sau download nếu hợp lệ
    if (canInsert(zoomItem, toolbar)) {
        const ref = toolbar.children[1] || null;
        toolbar.insertBefore(zoomItem, ref);
    }

    const zoomSelect = toolbar.querySelector('select[title="zoom level"]');
    if (zoomSelect) {
        // Đổi text "Automatic Width" thành "Auto"
        const autoOption = zoomSelect.querySelector('option[value="auto"]');
        if (autoOption) autoOption.textContent = "Auto";

        // Giữ lại một số lựa chọn cần thiết, xóa phần còn lại
        const allowed = ["auto", "100%", "150%", "200%"];
        Array.from(zoomSelect.options).forEach((opt) => {
            if (!allowed.includes(opt.value)) {
                zoomSelect.removeChild(opt);
            }
        });
    }

    // Gỡ bỏ class k-hidden của nút Download nếu có, đảm bảo nút luôn hiện
    if (downloadBtnElement) {
        downloadBtnElement.classList.remove("k-hidden");
    }
}


function moveModalFooterToContainer() {
    // Tìm phần tử #modalLoading
    const modalLoading = document.querySelector("#modalLoading");

    // Kiểm tra sự tồn tại của #modalLoading
    if (modalLoading) {
        // Tìm tất cả các phần tử có lớp .modal-footer bên trong #modalLoading
        const modalFooters = modalLoading.querySelectorAll(".modal-footer");

        // Tìm phần tử container nơi bạn muốn thêm các .modal-footer
        const container = document.querySelector(".container");

        // Kiểm tra sự tồn tại của container
        if (container) {
            // Lặp qua tất cả các .modal-footer và thêm chúng vào container
            modalFooters.forEach(function(footer) {
                container.appendChild(footer);
            });
        } else {
            console.log("Không tìm thấy phần tử container.");
        }
    } else {
        console.log("Không tìm thấy phần tử #modalLoading.");
    }
}

function UpdatePhieuNhapXuat() {
    addIosClassToModalBodyIfExists();
    setTimeout(() => {
        tryMoveDownloadToolbarToFooterAndReorder();
    }, 300);

    $(".wrapper-center").each(function() {
        var $wrapper = $(this);

        // Lặp qua tất cả các div con trong phần tử này
        $wrapper.find("div").each(function() {
            var $child = $(this);

            // Kiểm tra chiều cao và chiều rộng để xác định có thanh cuộn không
            if (
                $child[0].scrollHeight > $child.innerHeight() ||
                $child[0].scrollWidth > $child.innerWidth()
            ) {
                $child.scrollLeft($child.scrollLeft() + 282);
                $child.scrollTop($child.scrollTop() + 49);
            }
        });
    });
    var wrappers = document.querySelectorAll(".wrapper-center");
    wrappers.forEach(function(wrapper) {
        // Kiểm tra nếu phần tử có thanh cuộn
        if (
            wrapper.scrollHeight > wrapper.clientHeight ||
            wrapper.scrollWidth > wrapper.clientWidth
        ) {
            // Lấy tất cả các phần tử con có lớp '.k-text-layer' trong phần tử này
            var textLayers = wrapper.querySelectorAll(".k-text-layer");
            textLayers.forEach(function(child) {
                // Cuộn phần tử lên trên 333px
                child.scrollTop -= 494;
            });
        }
    });
}

function UpdateNhatKyPhieu() {
    setTimeout(function() {}, 500);
}

function UpdatePhieuDieuVan() {
    setTimeout(function() {}, 500);
}

function setFullHeight() {
    const vh = window.innerHeight * 0.01;
    document.documentElement.style.setProperty("--vh", `${vh}px`);
}



function UpdateGridToolbar(gridId) {
    const isMobile = window.innerWidth < 768 || window.innerHeight < 1113;
    const $grid = $("#" + gridId);

    if ($grid.length === 0 || !$grid.data("kendoGrid")) return;

    const $toolbar = $grid.find(".k-grid-toolbar");
    const $footer = $(".section-footer-left");

    if ($toolbar.length === 0 || $footer.length === 0) return;

    if (!$footer.find(".k-grid-toolbar").length) {
        const $clonedToolbar = $toolbar.clone(true, true); // clone với dữ liệu và sự kiện
        $footer.append($clonedToolbar); // hiển thị bản sao
        $toolbar.hide(); // ẩn bản gốc
    }
}

document.addEventListener("DOMContentLoaded", function() {
   
    copyImageToNavLink();
});

document.addEventListener("DOMContentLoaded", function() {
    var sidebarMenu = document.querySelector(
        "ul.nav.nav-pills.nav-sidebar.flex-column"
    );

    if (sidebarMenu) {
        // Tìm tất cả thẻ <a> bên trong sidebar (mọi cấp con)
        var aTags = sidebarMenu.querySelectorAll("a");

        var found = Array.from(aTags).some(
            (a) => a.id === "spindex_nhatkyphieu_tramcan"
        );

        if (found) {
            var newItem = document.createElement("li");
            newItem.classList.add("nav-item", "load-nhat-ky");

            var link = document.createElement("a");
            link.href = "/nhatkyphieu_tramcan/index";

            var icon = document.createElement("i");
            icon.classList.add("fas", "fa-sync");

            link.appendChild(icon);
            newItem.appendChild(link);

            var navbar = document.querySelector(".main-header .navbar-nav.ml-auto");

            if (navbar) {
                // Chèn vào vị trí thứ hai (index 1)
                var secondItem = navbar.children[1];
                if (secondItem) {
                    navbar.insertBefore(newItem, secondItem);
                } else {
                    navbar.appendChild(newItem);
                }
            }
        }
    }
});

function createCommentBox(
    element,
    xe,
    taixe,
    DonViVanTai,
    dau,
    cuoi,
    than,
    trangthai,
    trangThaiColor,
    TongDauNguon,
    TongCuoiNguon,
    khoiLuongBiNhap,
    khoiLuongBiXuat,
    soPhieu,
    ngayLapPhieu,
    tanDN,
    tanCN,
    chuyen,
    canDN,
    canCN,
    thongBaoGiaoThanSo,
    chenhLech,
    NguonThan,
    ThucXuat_ThoiDiemQuaCanStr,
    ThucNhap_ThoiDiemQuaCanStr
) {
    // Nếu đã có commentBox, xóa nó cùng overlay
    const $existingCommentBox = $(".commentBox");
    const $existingOverlay = $(".commentOverlay");
    if ($existingCommentBox.length > 0 || $existingOverlay.length > 0) {
        $existingCommentBox.remove();
        $existingOverlay.remove();
        return;
    }

    // Tạo lớp overlay mờ nền
    const $overlay = $("<div>").addClass("commentOverlay");
    $("body").append($overlay);

    // Tạo mới commentBox
    const $commentBox = $("<div>").addClass("card card-comment commentBox");

    // Tiêu đề (biển số xe) và nút đóng (x) sẽ nằm trong cùng $cardHeader
    const $cardHeader = $("<div>")
        .addClass("card-header bg-c-green text-white pl-2")
        .text(xe);

    // Tạo nút đóng và căn nó sang bên phải
    const $closeButton = $("<a>")
        .addClass("close-btn")
        .css("color", "var(--color-danger)") // Thêm màu từ biến CSS
        .text("X")
        .on("click", function(e) {
            e.stopPropagation();
            $(".commentBox").remove();
            $(".commentOverlay").remove();
        });

    // Đưa nút đóng vào header và căn nó sang bên phải
    const $headerContent = $("<div>").addClass("card-header-boc").css({
        display: "flex",
        justifyContent: "space-between",
        alignItems: "center",
        width: "100%",
        position: "sticky", // Make it sticky
        top: 0, // Stay on top
        zIndex: 9999, // Ensure it is above other content
        backgroundColor: "#fff", // Add background to prevent transparency overlap
    });

    $headerContent.append($cardHeader);
    $headerContent.append($closeButton); // Add the close button to the header

    // Tạo phần thân comment box
    const $cardBody = $("<div>").addClass("card-body");

    // Hàm kiểm tra giá trị trước khi thêm vào
    function addInfoGroup(label, value, isRed = false) {
        if (value && value !== null) {
            const $infoGroup = $("<div>")
                .addClass("info-group")
                .addClass("pt-2")
                .addClass("pb-2")
                .append($("<div>").text(`${label}: `).addClass("xe-info-label"));

            const $valueDiv = $("<div>").text(value).addClass("xe-info-value");

            if (isRed) {
                $valueDiv.css({
                    color: "red",
                    "font-weight": "600",
                });
            }

            $infoGroup.append($valueDiv);

            return $infoGroup;
        }
        return null;
    }

    const $taixe = addInfoGroup("Tài xế", taixe);
    const $infoGroup = addInfoGroup("Số phiếu", soPhieu, true); // Thêm màu đỏ cho "Số phiếu"
    const $infoGroup1 = addInfoGroup("Ngày lập", ngayLapPhieu);
    const $infoGroup2 = addInfoGroup("Thông báo số", thongBaoGiaoThanSo);
    const $infoGroup3 = addInfoGroup("Loại than", than);
    const $infoGroup3_1 = addInfoGroup("Chuyến", chuyen);

    const $infoGroup3_2 = addInfoGroup(
        "Thời điểm qua cân đầu nguồn",
        ThucXuat_ThoiDiemQuaCanStr
    );
    const $infoGroup3_3 = addInfoGroup(
        "Thời điểm qua cân cuối nguồn",
        ThucNhap_ThoiDiemQuaCanStr
    );
    const $infoGroup4 = addInfoGroup("Đơn vị vận tải", DonViVanTai);
    const $infoGroup5 = addInfoGroup("Điểm xuất phát", dau);
    const $infoGroup6 = addInfoGroup("Điểm đến", cuoi);
    const $infoGroup6_1 = addInfoGroup("Nguồn than", NguonThan);
    const $infoGroup7 = addInfoGroup("Tấn đầu nguồn", tanDN);
    const $infoGroup8 = addInfoGroup("Tấn cuối nguồn", tanCN);
    const $infoGroup9 = addInfoGroup("Cần đầu nguồn", canDN);
    const $infoGroup10 = addInfoGroup("Cần cuối nguồn", canCN);
    const $infoGroup11 = addInfoGroup("Tổng đầu nguồn", TongDauNguon);
    const $infoGroup12 = addInfoGroup("Tổng cuối nguồn", TongCuoiNguon);
    const $infoGroup13 = addInfoGroup("Khối lượng bị xuất", khoiLuongBiXuat);
    const $infoGroup14 = addInfoGroup("Khối lượng bị nhập", khoiLuongBiNhap);
    const $infoGroup15 = addInfoGroup("Chênh lệch", chenhLech);

    // Nút trạng thái (cũng dùng để đóng commentBox)
    const $trangthaiLink = $("<a>")
        .attr("href", "#")
        .text(trangthai)
        .css({
            color: trangThaiColor,
            textDecoration: "none",
        })
        .addClass("trangthai-info bg-c-blue p4 text-white w-100")
        .on("click", function(e) {
            e.preventDefault();
            $(".commentBox").remove();
            $(".commentOverlay").remove();
        });

    // Gắn các phần vào body
    $cardBody
        .append($taixe)
        .append($infoGroup)
        .append($infoGroup1)
        .append($infoGroup2)
        .append($infoGroup3)
        .append($infoGroup3_1)
        .append($infoGroup3_2)
        .append($infoGroup3_3)
        .append($infoGroup4)
        .append($infoGroup5)
        .append($infoGroup6)
        .append($infoGroup6_1)
        .append($infoGroup7)
        .append($infoGroup8)
        .append($infoGroup9)
        .append($infoGroup10)
        .append($infoGroup11)
        .append($infoGroup12)
        .append($infoGroup13)
        .append($infoGroup14)
        .append($infoGroup15)
        .append($trangthaiLink);

    $commentBox.append($headerContent).append($cardBody); // Use $headerContent for the header and append it to the body

    $("body").append($commentBox);

    // Hiển thị
    $commentBox.show();
}

document.addEventListener("DOMContentLoaded", function() {
    function checkConditionsAndCreateCommentBox(
        gridId,
        phieudieuvannhapkhau,
        spindex_phieudieuvannhapkhau,
        XeVanChuyen
    ) {
        if (!window.location.href.includes(phieudieuvannhapkhau)) {
            return;
        }

        const grid = $("#" + gridId).data("kendoGrid");
        if (!grid) {
            return;
        }

        const options = grid.getOptions();

        const hasXeVanChuyenColumn = options.columns.some(function(column) {
            return column.field === XeVanChuyen;
        });

        if (!hasXeVanChuyenColumn) {
            return;
        }

        const sidebarMenu = document.querySelector(
            "ul.nav.nav-pills.nav-sidebar.flex-column"
        );
        if (sidebarMenu) {
            const aTags = sidebarMenu.querySelectorAll("a");
            const found = Array.from(aTags).some(
                (a) => a.id === spindex_phieudieuvannhapkhau
            );
            if (!found) {
                return;
            }
        } else {
            return;
        }

        options.columns.forEach(function(column) {
            if (column.field === XeVanChuyen) {
                // Ghi đè template cho cột có tên field là 'XeVanChuyen'
                column.template = function(dataItem) {
                    const xe = dataItem[XeVanChuyen] || ""; // Biển số xe
                    const taixe = dataItem.TaiXeVanChuyen || ""; // Tài xế
                    const dau =
                        phieudieuvannhapkhau === "nhatkyphieu_tramcan" ?
                        dataItem.NoiXuatPhat :
                        dataItem.KhoXuatPhat || ""; // Điểm xuất phát
                    const cuoi =
                        phieudieuvannhapkhau === "nhatkyphieu_tramcan" ?
                        dataItem.NoiDen :
                        dataItem.KhoDen || ""; // Điểm đến
                    const than = dataItem.LoaiThan || ""; // Thân xe
                    const trangThaiId = dataItem.TrangThaiId || 0; // Trạng thái ID
                    const trangThai =
                        phieudieuvannhapkhau === "nhatkyphieu_tramcan" ?
                        dataItem.TrangThaiPhieu :
                        dataItem.TrangThai || ""; // Trạng thái phiếu

                    // Các thông tin bổ sung
                    const KhoiLuongBiNhap = dataItem.KhoiLuongBiNhap || "";
                    const KhoiLuongBiXuat = dataItem.KhoiLuongBiXuat || "";
                    const SoPhieu = dataItem.SoPhieu || "";
                    const NgayLapPhieu =
                        kendo.toString(
                            kendo.parseDate(dataItem.NgayLapPhieu),
                            "dd/MM/yyyy"
                        ) || "";
                    const DonViVanTai = dataItem.DonViVanTai || "";
                    const TanDN = dataItem.TanDN || "";
                    const TanCN = dataItem.TanCN || "";
                    const Chuyen = dataItem.Chuyen || "";
                    const CanDN = dataItem.CanDN || "";
                    const CanCN = dataItem.CanCN || "";
                    const ThongBaoGiaoThanSo = dataItem.ThongBaoGiaoThanSo || "";
                    const TongDauNguon = dataItem.TongDauNguon || "";
                    const TongCuoiNguon = dataItem.TongCuoiNguon || "";
                    const ChenhLech = dataItem.ChenhLech || "";
                    const NguonThan = dataItem.NguonThan || "";
                    const ThucNhap_ThoiDiemQuaCanStr =
                        kendo.toString(
                            kendo.parseDate(dataItem.ThucNhap_ThoiDiemQuaCanStr),
                            "HH:mm dd/MM/yyyy"
                        ) || "---";
                    const ThucXuat_ThoiDiemQuaCanStr =
                        kendo.toString(
                            kendo.parseDate(dataItem.ThucXuat_ThoiDiemQuaCanStr),
                            "HH:mm dd/MM/yyyy"
                        ) || "---";

                    // Xác định màu trạng thái dựa trên TrangThaiId
                    let trangThaiColor = "";
                    if ([0, 4, 7, 9].includes(trangThaiId)) {
                        trangThaiColor = "var(--color-danger)";
                    } else if ([2, 8].includes(trangThaiId)) {
                        trangThaiColor = "var(--color-primary)";
                    } else if ([3, 6].includes(trangThaiId)) {
                        trangThaiColor = "var(--color-warning)";
                    }

                    // Trả về template cho cột với tất cả các tham số được truyền vào
                    return `
            <div class="XeVanChuyen-boc" onclick="createCommentBox(this, '${xe}', '${taixe}', '${DonViVanTai}', '${dau}', '${cuoi}', '${than}', '${trangThai}', '${trangThaiColor}', '${TongDauNguon}', '${TongCuoiNguon}', '${KhoiLuongBiNhap}', '${KhoiLuongBiXuat}', '${SoPhieu}', '${NgayLapPhieu}', '${TanDN}', '${TanCN}', '${Chuyen}', '${CanDN}', '${CanCN}', '${ThongBaoGiaoThanSo}', '${ChenhLech}','${NguonThan}','${ThucXuat_ThoiDiemQuaCanStr}','${ThucNhap_ThoiDiemQuaCanStr}')">
              <div class="XeVanChuyen-bg"></div>
              <div class="XeVanChuyen-noidung">
                ${xe}
              </div>
            </div>
          `;
                };
            }
        });

        grid.setOptions(options);
    }

    setTimeout(function() {
        if (
            window.location.href.includes("phieudieuvannhapkhau") &&
            document.querySelector("#spindex_phieudieuvannhapkhau")
        ) {
            checkConditionsAndCreateCommentBox(
                "gridData",
                "phieudieuvannhapkhau",
                "spindex_phieudieuvannhapkhau",
                "XeVanChuyen"
            );
        } else if (
            window.location.href.includes("phieudieuvan_tramcan") &&
            document.querySelector("#spindex_phieudieuvan_tramcan")
        ) {
            checkConditionsAndCreateCommentBox(
                "gridData",
                "phieudieuvan_tramcan",
                "spindex_phieudieuvan_tramcan",
                "XeVanChuyen"
            );
        } else if (
            window.location.href.includes("nhatkyphieu_tramcan") &&
            document.querySelector("#spindex_nhatkyphieu_tramcan")
        ) {
            checkConditionsAndCreateCommentBox(
                "gridData",
                "nhatkyphieu_tramcan",
                "spindex_nhatkyphieu_tramcan",
                "BienSoXe"
            );
        } else if (
            window.location.href.includes("nhatlenhdieuvantongchotramcan") &&
            document.querySelector("#spindex_nhatlenhdieuvantongchotramcan")
        ) {
            checkConditionsAndCreateCommentBox(
                "gridData",
                "nhatlenhdieuvantongchotramcan",
                "spindex_nhatlenhdieuvantongchotramcan",
                "XeVanChuyen"
            );
        }
    }, 1000);
});

function XemChiTietCongViec()
{

}
function XemChiTietDuAn()
{
    
}

document.addEventListener('DOMContentLoaded', () => {
    setTimeout(function() {
        document.querySelectorAll('[data-bs-toggle="tab"]').forEach(function(tabButton) {
            tabButton.addEventListener('shown.bs.tab', function(event) {
                setTimeout(function() {
                    $('.header-title').each(function() {
                        var $header = $(this);
                        var $parentCol = $header.parent('[class^="col-"]');
                        var $row = $header.closest('.row');

                        if ($parentCol.length > 0) {

                            $row.hide();
                        } else {

                            $header.hide();
                        }
                    });
                }, 500);
                setTimeout(function() {
                    var $target = $('li.add-breadcum').first();

                    if ($target.length > 0) {


                        $('.header-title').each(function() {
                            $target.empty(); // Xóa nội dung cũ
                            $target.append($(this));
                        });
                    }
                }, 500); // Chờ 500ms rồi thực hiện
                const [firstTitle, ...restTitles] = document.querySelectorAll('.header-title');
                const breadcrumbLi = document.querySelector('li.add-breadcum');

                if (firstTitle && breadcrumbLi) {
                    breadcrumbLi.replaceChildren(firstTitle);
                    restTitles.forEach(el => el.remove());
                }

            });
        });
    }, 500);
});


$(document).ready(function() {
    setTimeout(function() {
        $('.header-title').each(function() {
            var $header = $(this);
            var $parentCol = $header.parent('[class^="col-"]');
            var $row = $header.closest('.row');

            if ($parentCol.length > 0) {
                // Nếu cha trực tiếp là .col-* => ẩn nguyên .row
                $row.hide();
            } else {
                // Nếu không => chỉ ẩn chính .header-title
                $header.hide();
            }
        });
    }, 500);
});
$(document).ready(function() {
    setTimeout(function() {
        var $target = $('li.add-breadcum').first();

        if ($target.length > 0) {


            $('.header-title').each(function() {
                $target.empty(); // Xóa nội dung cũ
                $target.append($(this));
            });
        }
    }, 500); // Chờ 500ms rồi thực hiện
});

function createImageAndOpenWebsite(imageId, url, imageSrc, altText) {

    var img = document.createElement("img");


    img.id = imageId;
    img.src = imageSrc;
    img.alt = altText;


    img.style.cursor = "pointer";

    // Thêm hình ảnh vào body hoặc một phần tử cụ thể trong trang
    document.body.appendChild(img);

    // Thêm sự kiện click cho hình ảnh
    img.addEventListener("click", function() {
        // Mở trang web khi nhấp vào hình ảnh
        window.open(url, "_blank"); // Mở trang trong cửa sổ/tab mới
    });
}




function loadCards(url, searchValue = "") {
    $.getJSON(url, { search: searchValue }, function (data) {
        var reportContainer = $("#reportContainer");
        reportContainer.empty();

        if (data.length === 0) {
            reportContainer.append('<p class="text-center text-muted">Không tìm thấy chức năng nào.</p>');
            return;
        }

        const btnClasses = [
            "btn btn-primary",
            "btn btn-success",
            "btn btn-info",
            "btn btn-warning",
            "btn btn-danger"
        ];

        data.forEach(function (item, index) {
            var classIndex = index % btnClasses.length;
            var btnClass = btnClasses[classIndex];

            var card = `
                <div class="col-md-4 mb-3">
                    <div class="card shadow h-100">
                        <div class="card-body text-center">
                            <h5 class="" style="color:var(--text-primary);">${item.Name}</h5>
                          
                        </div>
                        <div class="card-footer text-center">
                            <button class="${btnClass}" onclick="window.open('${item.Url}', '_self')">Chi tiết</button>
                        </div>
                    </div>
                </div>
            `;
            reportContainer.append(card);
        });
    });
}




$(document).ready(function() {
    setFullHeight();

    removeRowAndColClassFromToolbar();
    moveSinhNhatContent();



    setTimeout(function() {

     
      


    function applyComboBoxAutoHeight(selector = ".k-combobox") {
        $(selector).each(function () {
            var combo = $(this).data("kendoDropDownList");

            if (combo) {
                combo.unbind("open"); // Tránh bind trùng sự kiện nếu gọi nhiều lần

                combo.bind("open", function (e) {
                    var comboInstance = e.sender;
                    var popupElement = comboInstance.popup.element;
                    var offsetTop = comboInstance.wrapper.offset().top + comboInstance.wrapper.outerHeight();
                    var spaceBelow = $(window).height() - offsetTop - 10; // chừa 10px

                    // Nếu dropdown vượt quá đáy màn hình, điều chỉnh lại chiều cao list
                    if (spaceBelow < comboInstance.list.height()) {
                        comboInstance.list.height(spaceBelow);
                    } else {
                        // Trả về mặc định nếu không vượt (phục hồi khi resize hoặc scroll lên)
                        comboInstance.list.height(""); 
                    }
                });
            }
        });
    }
        function createImageAndOpenWebsite(imageId, url, imageSrc, altText) {
            // Tạo thẻ img mới
            var img = document.createElement("img");

            // Thiết lập id cho hình ảnh, nguồn hình ảnh và văn bản thay thế
            img.id = imageId;
            img.src = imageSrc; // Đường dẫn tới hình ảnh
            img.alt = altText; // Văn bản thay thế cho hình ảnh

            // Tùy chọn: Thiết lập kiểu dáng cho hình ảnh
            img.style.cursor = "pointer"; // Hiển thị con trỏ "pointer" khi hover vào ảnh

            // Thêm hình ảnh vào body hoặc một phần tử cụ thể trong trang
            document.body.appendChild(img);

            // Thêm sự kiện click cho hình ảnh
            img.addEventListener("click", function() {
                // Mở trang web khi nhấp vào hình ảnh
                window.open(url, "_blank"); // Mở trang trong cửa sổ/tab mới
            });
        }

        function toggleButtonOnMouseMove(buttonId, offset) {
            const btn = $("#" + buttonId); // Chọn nút theo ID
            const screenWidth = window.innerWidth;
            const screenHeight = window.innerHeight;

            // Lắng nghe sự kiện di chuyển chuột
            $(document).on("mousemove", function(e) {
                const fromRight = screenWidth - e.clientX;
                const fromTop = e.clientY;
                const fromBottom = screenHeight - e.clientY;

            
                if (fromRight <= offset && fromTop >= 227 && fromBottom >= 227) {
                    btn.show(); // Hiển thị nút
                } else {
                    btn.hide(); // Ẩn nút
                }
            });
        }


        setInputGroupProperties();
        updatePagerLabel();


        moveSinhNhatContent();

        updatePagerLabel();


        addErrorButtonToFooter();

        

        $(window).on("resize", setInputGroupProperties);

        
        
        $(window).on("resize", updatePagerLabel);
        $(window).on("resize", setFullHeight);
        

        applyComboBoxAutoHeight();
       
        copyImageToNavLink();
        toggleButtonOnMouseMove("fixedDetailMenuBtn", 41);
        toggleButtonOnMouseMove("projectMenuBtn", 41);
    }, 500);
});

var UiCommon = (function () {

    // ===== ROW MENU FLOAT =====
    function closeRowMenu() {
        $(".row-menu-float").remove();
    }

    function openRowMenu(e, btn) {
        e.preventDefault();
        e.stopPropagation();

        var $btn = $(btn);
        var $src = $btn.next(".row-menu");
        if (!$src.length) return;

        var key = btn.id;
        if (!key) {
            key = "row_btn_" + new Date().getTime() + "_" + Math.floor(Math.random() * 10000);
            btn.id = key;
        }

        var $old = $(".row-menu-float");
        if ($old.attr("data-owner") === key) {
            closeRowMenu();
            return;
        }

        closeRowMenu();

        var $menu = $("<div class='dropdown-menu shadow row-menu row-menu-float'></div>");
        $menu.html($src.html());
        $menu.attr("data-owner", key);
        $("body").append($menu);

        var offset = $btn.offset();
        var menuW = $menu.outerWidth();
        var menuH = $menu.outerHeight();
        var btnW = $btn.outerWidth();
        var btnH = $btn.outerHeight();

        var left = offset.left + btnW - menuW;
        var top = offset.top + btnH + 6;

        // Fix overflow
        var minLeft = 8;
        var maxLeft = $(window).width() - menuW - 8;

        if (left < minLeft) left = minLeft;
        if (left > maxLeft) left = maxLeft;

        var viewBottom = $(window).scrollTop() + $(window).height() - 8;

        if (top + menuH > viewBottom) {
            top = offset.top - menuH - 6;
        }

        if (top < $(window).scrollTop() + 8) {
            top = $(window).scrollTop() + 8;
        }

        $menu.css({
            display: "block",
            position: "absolute",
            top: top,
            left: left,
            zIndex: 99999
        });
    }

    // ===== GRID HEIGHT =====
    function updateGridHeight(gridId) {
        var grid = $("#" + gridId).data("kendoGrid");
        if (!grid) return;

        var winH = $(window).height();
        var top = $("#" + gridId).offset().top || 0;
        var bottom = 16;
        var minH = 360;

        var h = winH - top - bottom;
        if (h < minH) h = minH;

        grid.wrapper.height(h);

        var headerH = grid.wrapper.find(".k-grid-header").outerHeight() || 0;
        var pagerH = grid.wrapper.find(".k-pager-wrap").outerHeight() || 0;
        var contentH = h - headerH - pagerH - 2;

        if (contentH > 120) {
            grid.wrapper.find(".k-grid-content").height(contentH);
            grid.wrapper.find(".k-grid-content-locked").height(contentH);
        }

        grid.resize();
    }

    // ===== GLOBAL EVENTS =====
    function initGlobal(gridId, keywordSelector, filterCardSelector) {

        // click ngoài đóng menu
        $(document).on("click", closeRowMenu);

        // click trong menu không đóng
        $(document).on("click", ".row-menu-float", function (e) {
            e.stopPropagation();
        });

        // scroll / resize
        $(window).on("resize scroll", function () {
            closeRowMenu();
            updateGridHeight(gridId);
        });

        $(document).on("scroll", ".k-grid-content", closeRowMenu);

        // Ctrl + F mở filter
        $(document).on("keydown.uiCommon", function (e) {
            if ((e.ctrlKey || e.metaKey) && (e.key === "f" || e.key === "F")) {
                e.preventDefault();

                if (filterCardSelector) {
                    $(filterCardSelector).removeClass("d-none");
                }

                setTimeout(function () {
                    if (keywordSelector) {
                        $(keywordSelector).focus().select();
                    }
                    updateGridHeight(gridId);
                }, 80);
            }
        });
    }

    return {
        openRowMenu: openRowMenu,
        closeRowMenu: closeRowMenu,
        updateGridHeight: updateGridHeight,
        initGlobal: initGlobal
    };

})();
$(document).keyup(function (e) {
    if (e.key === "Escape") {
        removeElementsByClass('modal-backdrop', false);
    }
});

function removeElementsByClass(className) {
    const elements = document.getElementsByClassName(className);
    while (elements.length > 0) {
        elements[0].parentNode.removeChild(elements[0]);
    }
}

function AjaxRating(id, value) {
    var dv = "#dv_" + id;
    var num = 1;
    if (value == 'M') {
        num = 2;
    }
    else if (value == 'T') {
        num = 3;
    }
    var ratingInstance = $(dv).kendoRating({
        min: 1,
        max: 3,
        value: num,
        itemTemplate: "<i class='k-icon k-i-heart-outline'></i>",
        selectedTemplate: "<i class='k-icon k-i-heart'></i>"
    }).data("kendoRating");
}

function DownloadTepDinhKem(url, fileName) {
    window.location.href = '@Url.Action("Download", "Home")?filePath=' + decodeURI(url) + "&fileName=" + fileName;
}

function DocViewerViewFile(url) {
    $.ajax({
        type: 'GET',
        url: '/DocViewer/ShowPopupDocumentReader',
        data: "documentUrl=" + decodeURI(url),
        success: function (data, textstatus) {
            if (data != '') {
                $("#viewfileDocViewer").empty();
                $("#viewfileDocViewer").append(data).ready(function () {
                });
            }
        },
            error: function (XMLHttpRequest, textStatus, errorThrown) {
        }
    });
}

function smpopupDownloadTepDinhKem(url) {
    showLoading(true);
    window.location.href = '/Files/Download?filePath=' + decodeURI(url);
    showLoading(false);
}

function smpopupDocViewerViewFile(url) {
    $.ajax({
        type: 'GET',
        url: '/DocViewer/smPopup',
        data: "documentUrl=" + decodeURI(url),
        success: function (data, textstatus) {
            if (data != '') {
                $("#popupProcessReader").empty();
                $("#popupProcessReader").append(data).ready(function () {
                });
            }
        },
        error: function (XMLHttpRequest, textStatus, errorThrown) {
            toastr.error(errorThrown);
        }
    });
}

function smpopupErrorFile(html) {
    $.ajax({
        type: 'GET',
        url: '/DocViewer/smPopup',
        data: "documentUrl=" + decodeURI(url),
        success: function (data) {
            $("#popupProcessReader").empty();
            $("#popupProcessReader").append(html).ready(function () {
            });
        },
        error: function (XMLHttpRequest, textStatus, errorThrown) {
            toastr.error(errorThrown);
        }
    });
}

function smOpenFile(idfile) {
    var id = parseInt(idfile);
    if (id > 0) {
        $("#intid").val(id);
        var idd = "id_" + idfile;
        var elements = document.getElementsByClassName('k-button'); // get all elements
        for (var i = 0; i < elements.length; i++) {
            elements[i].style.backgroundColor = "white";
        }
        document.getElementById(idd).style.backgroundColor = "#5eba7d";
        var url = '/File/AjaxOpenFile';
        $.ajax({
            url: url,
            type: "GET",
            data: { 'idfile': id },
            beforeSend: function () {
                kendo.ui.progress($("#viewfileDocViewer"), true);
            },
            success: function (response) {
                if (response.Result != "FILENOTFOUND") {
                    if (response.Download == "") {
                        var encoded = encodeURIComponent(response.Description);
                        DocViewerViewFile(encoded);
                    }
                    else {
                        showErrorNotify(response.Result);
                        $('#viewfileDocViewer').html("<div style='padding:45px;font-size:116%'><i class='downloadico'></i><a href='" + response.Result + "'><span class='aihoanthanh'>" + "Tải về máy</span></a></div>");
                    }
                }
                else {
                    $('#viewfileDocViewer').html("");
                }
            }
        });
    }
}

function smViewPopupFile(idfile) {
    var id = parseInt(idfile);
    if (id > 0) {
        $("#intid").val(id);
        var idd = "id_" + idfile;
        var elements = document.getElementsByClassName('k-button'); // get all elements
        for (var i = 0; i < elements.length; i++) {
            elements[i].style.backgroundColor = "white";
        }
        var elementidd = document.getElementById(idd)
        if (elementidd != null) {
            elementidd.style.backgroundColor = "#5eba7d";
        }
        var url = '/File/AjaxOpenFile';
        $.ajax({
            url: url,
            type: "GET",
            data: { 'idfile': id },
            beforeSend: function () {
                kendo.ui.progress($("#popupProcessReader"), true);
            },
            success: function (response) {
                if (response.Result != "FILENOTFOUND") {
                    if (response.Download == "") {
                        var encoded = encodeURIComponent(response.Description);
                        smpopupDocViewerViewFile(encoded);
                    }
                    else {
                        showErrorNotify(response.Result);
                        $('#popupProcessReader').html("<div style='padding:38px;font-size:116%'><i class='downloadico'></i><a href='" + response.Result + "'><span class='aihoanthanh'>" + "Tải về máy</span></a></div>");
                    }
                }
                else {
                    showErrorNotify("Không tìm thấy file");
                }
                kendo.ui.progress($("#popupProcessReader"), false);
            },
            error: function (XMLHttpRequest, textStatus, errorThrown) {
                kendo.ui.progress($("#popupProcessReader"), false);
            }
        });
    }
}

function viewAIFilesLoadingPopupFile(idfile, intloai) {
    var id = parseInt(idfile);
    if (id > 0) {
        $("#intid").val(id);
        var idd = "id_" + idfile;
        var elements = document.getElementsByClassName('k-button'); // get all elements
        for (var i = 0; i < elements.length; i++) {
            elements[i].style.backgroundColor = "white";
        }
        var elementidd = document.getElementById(idd)
        if (elementidd != null) {
            elementidd.style.backgroundColor = "#5eba7d";
        }
        var url = '/File/AIFilesLoading';
        $.ajax({
            url: url,
            type: "GET",
            data: { 'idfile': id, 'intloai': intloai },
            beforeSend: function () {
                kendo.ui.progress($("#popupProcessReader"), true);
            },
            success: function (response) {
                if (response.Result == "OK") {
                    var encoded = encodeURIComponent(response.Description);
                    smpopupDocViewerViewFile(encoded);
                }
                else {
                    showErrorNotify(response.Description);
                }
                kendo.ui.progress($("#popupProcessReader"), false);
            },
            error: function (XMLHttpRequest, textStatus, errorThrown) {
                kendo.ui.progress($("#popupProcessReader"), false);
            }
        });
    }
}

function smReadFile(idfile) {
    var id = parseInt(idfile);
    if (id > 0) {
        $("#intid").val(id);
        var idd = "id_" + idfile;
        var elements = document.getElementsByClassName('k-file'); // get all elements
        for (var i = 0; i < elements.length; i++) {
            elements[i].style.backgroundColor = "white";
        }
        document.getElementById(idd).style.backgroundColor = "#5eba7d";
        var url = '/File/AjaxOpenFile';
        $.ajax({
            url: url,
            type: "GET",
            data: { 'idfile': id },
            beforeSend: function () {
                kendo.ui.progress($("#popupProcessReader"), true);
            },
            success: function (response) {
                if (response.Result != "FILENOTFOUND") {
                    if (response.Download == "") {
                        var encoded = encodeURIComponent(response.Description);
                        smpopupDocViewerViewFile(encoded);
                    }
                    else {
                        $('#popupProcessReader').html("<div style='padding:38px;font-size:116%'><i class='downloadico'></i><a href='" + response.Result + "'><span class='aihoanthanh'>" + "Tải về máy</span></a></div>");
                    }
                }
                else {
                    $('#popupProcessReader').html("");
                }
                kendo.ui.progress($("#popupProcessReader"), false);
            },
            error: function (XMLHttpRequest, textStatus, errorThrown) {
                kendo.ui.progress($("#popupProcessReader"), false);
            }
        });
    }
}

function autoResize(iframe) {
    $(iframe).height($(iframe).contents().find('html').height());
}
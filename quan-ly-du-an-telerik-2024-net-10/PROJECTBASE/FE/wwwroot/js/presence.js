/* Nhịp hiện diện: báo cho máy chủ biết người dùng đang mở SmartBee và bao lâu chưa thao tác.
   Nạp trong _Layout.cshtml: <script src="~/js/presence.js" data-url="..."> */
(function () {
    'use strict';
    var url = document.currentScript && document.currentScript.getAttribute('data-url');
    if (!url || !window.fetch) return;

    var CHU_KY = 45000;
    var CACH_TOI_THIEU = 15000;
    var KEY = 'SmartBee.presence.clientId';
    var thaoTacCuoi = Date.now();
    var guiCuoi = 0;
    var dangGui = false;

    function taoMa() {
        // crypto.randomUUID chỉ có trên HTTPS nên phải có phương án dự phòng
        return window.crypto && crypto.randomUUID
            ? crypto.randomUUID()
            : Date.now().toString(36) + '-' + Math.random().toString(36).slice(2) + Math.random().toString(36).slice(2);
    }

    var clientId = null;
    try {
        clientId = localStorage.getItem(KEY);
        if (!clientId) {
            clientId = taoMa();
            localStorage.setItem(KEY, clientId);
        }
    } catch (_) { }
    // Không có localStorage: để máy chủ gộp về một phiên, tránh mỗi lần chuyển trang thành một thiết bị mới

    function gui() {
        if (dangGui) return;
        dangGui = true;
        guiCuoi = Date.now();
        fetch(url, {
            method: 'POST',
            credentials: 'same-origin',
            headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest' },
            body: JSON.stringify({ ClientId: clientId, IdleSeconds: Math.max(0, Math.round((Date.now() - thaoTacCuoi) / 1000)) })
        }).then(function (res) {
            return res.status === 200 ? res.json() : null;
        }).then(function (data) {
            if (!data || typeof data.SoOnline !== 'number') return;
            var badge = document.getElementById('sbOnlineCounter');
            if (badge) badge.textContent = data.SoOnline;
            var nut = document.getElementById('sbOnlineTrigger');
            if (nut) nut.title = data.SoOnline + ' người dùng đang online' + (nut.hasAttribute('data-chi-so') ? '' : ' — bấm để xem danh sách');
        }).catch(function () { }).then(function () {
            dangGui = false;
        });
    }

    function ghiThaoTac() {
        var now = Date.now();
        // Vừa quay lại sau khi treo máy: báo ngay để trạng thái đổi liền, không đợi hết chu kỳ
        var quayLai = now - thaoTacCuoi > 60000 && now - guiCuoi > CACH_TOI_THIEU;
        thaoTacCuoi = now;
        if (quayLai) gui();
    }

    ['mousedown', 'mousemove', 'keydown', 'wheel', 'touchstart'].forEach(function (ten) {
        document.addEventListener(ten, ghiThaoTac, { passive: true, capture: true });
    });
    document.addEventListener('visibilitychange', function () {
        if (!document.hidden && Date.now() - guiCuoi > CACH_TOI_THIEU) gui();
    });

    setInterval(gui, CHU_KY);
    gui();
})();

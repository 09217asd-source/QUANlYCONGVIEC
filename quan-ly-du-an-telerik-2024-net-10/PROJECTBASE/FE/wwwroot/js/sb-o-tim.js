/* =====================================================================================================
   Ô TÌM KIẾM GỌN (30/11/2026) — áp cho MỌI màn hình (nạp ở _Layout):
   ô nhập tìm kiếm có nút / biểu tượng kính lúp đứng KẾ BÊN (input-group-append/prepend, hoặc nút ngay sau ô)
   → tự nhúng nút/biểu tượng vào BÊN TRONG ô (nút bên phải, biểu tượng trang trí bên trái). Không sửa từng view.
   - Nút giữ nguyên sự kiện gốc (onclick, submit…), chỉ đổi chỗ + thu gọn thành biểu tượng (chữ "Tìm kiếm" thành tooltip).
   - Bỏ qua: ô của Kendo (k-input/k-widget), nhóm có nhiều nút, ô đã có biểu tượng bên trong.
   - Popup/partial nạp sau: theo dõi DOM (chỉ xét phần tử mới thêm; đánh dấu đã xử lý nên không lặp).
   ===================================================================================================== */
(function () {
    'use strict';
    if (window.sbOTim) return;
    var LOAI_O = /^(text|search|)$/i;

    function laKinhLup(el) {
        return !!(el && el.querySelector && el.querySelector('i.fa-search, i.fa-magnifying-glass, .k-i-search, .k-i-zoom'));
    }
    function laO(el) {
        return el && el.tagName === 'INPUT' && LOAI_O.test(el.getAttribute('type') || '') && !el.closest('.sb-otim')
            && !el.classList.contains('k-input') && !el.closest('.k-widget, .k-picker, .k-input, .k-dropdownlist, .k-combobox, .k-datepicker, .k-numerictextbox');
    }
    // Phần tử "nút" thật: chính nó, hoặc khung input-group-append/prepend chỉ chứa đúng 1 nút/biểu tượng
    function laNutTim(el) { return laKinhLup(el); }
    // Nút "chỉ biểu tượng" (×, lọc…) đi kèm nút tìm trong cùng nhóm
    function laNutBieuTuong(el) {
        if (!el || !/^(BUTTON|A|SPAN)$/.test(el.tagName) || el.querySelector('input, select, textarea')) return false;
        if (el.tagName === 'SPAN' && !el.classList.contains('input-group-text')) return false;
        return !!el.querySelector('i') && (el.textContent || '').replace(/\s+/g, '').length <= 2;
    }
    // Lấy các nút phía một bên ô: khung input-group-append/prepend (≤3 nút) hoặc 1 nút/biểu tượng đứng liền
    function benCanh(el) {
        if (!el) return null;
        if (el.classList.contains('input-group-append') || el.classList.contains('input-group-prepend')) {
            var ds = Array.prototype.slice.call(el.children);
            if (!ds.length || ds.length > 3) return null;
            for (var i = 0; i < ds.length; i++) if (!laNutTim(ds[i]) && !laNutBieuTuong(ds[i])) return null;
            return { khung: el, nut: ds };
        }
        if ((el.tagName === 'BUTTON' || (el.tagName === 'A' && el.classList.contains('btn')) || el.classList.contains('input-group-text')) && (laNutTim(el) || laNutBieuTuong(el)))
            return { khung: null, nut: [el] };
        return null;
    }
    function boChu(nut) {
        // Nút có chữ "Tìm kiếm": chữ chuyển thành tooltip, chỉ còn biểu tượng
        var chu = (nut.textContent || '').replace(/\s+/g, ' ').trim();
        if (chu && !nut.getAttribute('title')) nut.setAttribute('title', chu);
        if (chu && !nut.getAttribute('aria-label')) nut.setAttribute('aria-label', chu);
    }
    var O = 28;   // bề rộng mỗi nút trong ô
    function xuLyO(o) {
        if (!laO(o)) return;
        var trai = benCanh(o.previousElementSibling), phai = benCanh(o.nextElementSibling);
        var coTim = (trai && trai.nut.some(laNutTim)) || (phai && phai.nut.some(laNutTim));
        if (!coTim) return;
        // Bên phải đã có nút tìm thật → biểu tượng kính lúp trang trí bên trái là thừa (2 kính lúp), bỏ đi cho gọn
        if (trai && phai && phai.nut.some(laNutTim) && trai.nut.every(function (n) { return n.tagName === 'SPAN' && !n.getAttribute('onclick'); })) {
            if (trai.khung) trai.khung.remove(); else trai.nut.forEach(function (n) { n.remove(); });
            trai = null;
        }
        var nhom = o.parentElement;
        var vo = document.createElement('span'); vo.className = 'sb-otim';
        o.parentNode.insertBefore(vo, o); vo.appendChild(o);
        o.classList.remove('border-left-0', 'border-right-0', 'rounded-0');
        function dat(ben, x, thuTu) {
            if (!x) return 0;
            var ds = ben === 'phai' ? x.nut.slice().reverse() : x.nut;   // bên phải: nút cuối nằm sát mép
            ds.forEach(function (n, i) {
                n.classList.add('sb-otim-nut', 'sb-otim-' + ben);
                if (n.tagName === 'SPAN' && !n.getAttribute('onclick')) n.classList.add('sb-otim-nut--trangtri');
                n.style[ben === 'phai' ? 'right' : 'left'] = (3 + i * O) + 'px';
                boChu(n); vo.appendChild(n);
            });
            if (x.khung && !x.khung.children.length) x.khung.remove();
            return ds.length;
        }
        var nt = dat('trai', trai), np = dat('phai', phai);
        if (nt) o.style.setProperty('padding-left', (8 + nt * O) + 'px', 'important');
        if (np) o.style.setProperty('padding-right', (8 + np * O) + 'px', 'important');
        if (nhom && nhom.classList.contains('input-group')) nhom.classList.add('sb-otim-nhom');
    }
    function quet(goc) {
        if (!goc || !goc.querySelectorAll) return;
        var ds = goc.querySelectorAll('i.fa-search, i.fa-magnifying-glass'), xong = [];
        for (var i = 0; i < ds.length; i++) {
            var nut = ds[i].closest('button, a.btn, .input-group-text');
            if (!nut || nut.closest('.sb-otim') || nut.closest('.k-grid-toolbar .k-grid-search, .k-toolbar .k-searchbox')) continue;
            var k = nut.parentElement && (nut.parentElement.classList.contains('input-group-append') || nut.parentElement.classList.contains('input-group-prepend')) ? nut.parentElement : nut;
            var o = laO(k.previousElementSibling) ? k.previousElementSibling : laO(k.nextElementSibling) ? k.nextElementSibling : null;
            if (o && xong.indexOf(o) < 0) { xong.push(o); try { xuLyO(o); } catch (e) { } }
        }
    }
    function cssMot() {
        if (document.getElementById('sbOTimCss')) return;
        var st = document.createElement('style'); st.id = 'sbOTimCss';
        st.textContent =
            '.sb-otim{position:relative;display:flex;align-items:center;min-width:0;flex:1 1 auto}' +
            '.input-group>.sb-otim{flex:1 1 auto;width:1%}' +
            '.sb-otim>input{width:100%;min-width:0}' +
            '.input-group.sb-otim-nhom>.sb-otim>input{border-radius:var(--radius-md,.25rem)!important}' +
            '.sb-otim>.sb-otim-nut{position:absolute;top:50%;transform:translateY(-50%);margin:0!important;' +
            'width:28px;height:calc(100% - 6px);min-height:22px;max-height:32px;padding:0!important;border:0!important;border-radius:6px!important;' +
            'background:transparent!important;box-shadow:none!important;color:var(--primary-color,#5856d6)!important;font-size:0!important;line-height:1;' +
            'display:flex!important;align-items:center;justify-content:center;cursor:pointer;z-index:3}' +
            'html body .sb-otim>.sb-otim-nut,html body .sb-otim>.sb-otim-nut.btn,html body .sb-otim>.sb-otim-nut.btn:focus{color:var(--primary-color,#5856d6)!important;background:transparent!important}' +
            '.sb-otim>.sb-otim-nut i{font-size:13px!important;margin:0!important;color:inherit!important}' +
            '.sb-otim>.sb-otim-nut .fa-times{color:var(--text-muted,#8a94a6)}' +
            '.sb-otim>.sb-otim-nut:hover{background:color-mix(in srgb,var(--primary-color,#5856d6) 10%,transparent)!important}' +
            'html body .sb-otim>.sb-otim-nut--trangtri{color:var(--text-muted,#8a94a6)!important;pointer-events:none;cursor:default}' +
            '.sb-otim>.sb-otim-nut--trangtri:hover{background:transparent!important}';
        document.head.appendChild(st);
    }
    var cho = [], hen = 0;
    function chay() { hen = 0; var ds = cho; cho = []; for (var i = 0; i < ds.length; i++) if (ds[i].isConnected) quet(ds[i]); }
    function batDau() {
        cssMot(); quet(document.body);
        if (!window.MutationObserver) return;
        // Chỉ xét phần tử mới thêm; thao tác của chính hàm này tạo thay đổi DOM nhưng lần quét sau không còn gì để làm (đã đánh dấu .sb-otim) → không lặp
        new MutationObserver(function (list) {
            for (var i = 0; i < list.length; i++) {
                var a = list[i].addedNodes;
                for (var j = 0; j < a.length; j++) if (a[j].nodeType === 1 && !(a[j].classList && a[j].classList.contains('sb-otim'))) cho.push(a[j]);
            }
            if (cho.length && !hen) hen = setTimeout(chay, 60);
        }).observe(document.body, { childList: true, subtree: true });
    }
    window.sbOTim = { quet: quet };
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', batDau); else batDau();
})();

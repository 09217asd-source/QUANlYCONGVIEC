/* Phase 21b (30/11/2026): logo / tên đơn vị hiển thị của khách hàng (DM_CHUDAUTU dùng chung).
   SBKhLogo.html({Logo, TenVietTat, TenToChuc}, cỡ)  → <span> logo, hoặc huy hiệu chữ theo tên đơn vị khi chưa có logo.
   SBKhLogo.nap(ids)                                 → Promise {id(lowercase): {Logo, TenVietTat, TenToChuc}} (có bộ nhớ đệm).
   SBKhLogo.gan($vung)                               → tìm [data-kh-logo="<Id>"] trong vùng, nạp 1 lần rồi vẽ.
   SBKhLogo.sua(id, ten, xong)                       → hộp thoại tải logo (thu nhỏ ≤256px ở trình duyệt) + tên viết tắt + bỏ logo. */
(function (w, $) {
    if (!$ || w.SBKhLogo) return;
    var URL_DS = '/ChuDauTu/LogoList', URL_LUU = '/ChuDauTu/LogoLuu', nho = {};
    var MAU = ['#2563eb', '#0891b2', '#059669', '#ca8a04', '#ea580c', '#dc2626', '#db2777', '#7c3aed', '#4f46e5', '#0d9488'];
    var BO = { 'cong': 1, 'ty': 1, 'tnhh': 1, 'cp': 1, 'co': 1, 'phan': 1, 'tinh': 1, 'thanh': 1, 'pho': 1, 'va': 1, 'cua': 1, 'huyen': 1, 'xa': 1, 'phuong': 1, 'tp': 1 };
    function e(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function boDau(s) { return String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D'); }
    // Chữ viết tắt: tên viết tắt ngắn (≤4 ký tự) dùng luôn; còn lại lấy chữ đầu các từ có nghĩa (tối đa 3)
    function chuTat(k) {
        var t = (k.TenVietTat || '').trim();
        if (t && t.replace(/\s/g, '').length <= 4) return t.replace(/\s/g, '').toUpperCase();
        var ten = (t || k.TenToChuc || '').replace(/^[A-Za-z0-9_.]{2,20}\s+-\s+/, '')
            .replace(/(ủ|u)y ban nhân dân/gi, 'UBND').replace(/hội đồng nhân dân/gi, 'HĐND');
        var tu = ten.split(/[\s,.\-()]+/).filter(Boolean), chon = tu.filter(function (x) { return !BO[boDau(x).toLowerCase()]; });
        if (!chon.length) chon = tu;
        // từ viết tắt sẵn (UBND, HĐND, STP…) giữ nguyên; còn lại lấy chữ đầu, bỏ dấu (giữ Đ)
        var vt = chon.filter(function (x) { return /^[A-ZĐ]{2,4}$/.test(x); })[0];
        var kq = vt || chon.slice(0, 3).map(function (x) { return x.charAt(0); }).join('');
        return kq.split('').map(function (c) { return c === 'Đ' || c === 'đ' ? 'Đ' : boDau(c); }).join('').toUpperCase().slice(0, 4) || '?';
    }
    function mau(s) { var h = 0; s = String(s || ''); for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return MAU[h % MAU.length]; }
    function html(k, co) {
        k = k || {}; co = co || 32; var ten = k.TenVietTat || k.TenToChuc || '';
        var st = 'display:inline-flex;align-items:center;justify-content:center;flex:0 0 auto;width:' + co + 'px;height:' + co + 'px;border-radius:' + Math.round(co / 4) + 'px;overflow:hidden;vertical-align:middle;';
        if (k.Logo) return '<span class="sb-khlogo" title="' + e(k.TenToChuc || ten) + '" style="' + st + 'background:#fff;border:1px solid rgba(0,0,0,.08)"><img src="' + e(k.Logo) + '" alt="" style="max-width:100%;max-height:100%;object-fit:contain"></span>';
        var ct = chuTat(k), fs = co * (ct.length >= 4 ? 0.27 : ct.length === 3 ? 0.32 : 0.4);
        return '<span class="sb-khlogo" title="' + e(k.TenToChuc || ten) + '" style="' + st + 'background:' + mau(k.TenToChuc || ten) + ';color:#fff;font-weight:700;font-size:' + Math.max(8, Math.round(fs)) + 'px;letter-spacing:0;line-height:1;white-space:nowrap">' + e(ct) + '</span>';
    }
    function nap(ids) {
        ids = (ids || []).map(function (x) { return String(x).toLowerCase(); }).filter(function (x) { return x && !(x in nho); });
        if (!ids.length) return $.Deferred().resolve(nho).promise();
        return $.post(URL_DS, { ids: ids.join(',') }).then(function (r) {
            ids.forEach(function (i) { nho[i] = nho[i] || null; });
            ((r && r.Data) || []).forEach(function (x) { nho[String(x.Id).toLowerCase()] = x; });
            return nho;
        }, function () { return nho; });
    }
    function gan($v) {
        var $el = $($v || document).find('[data-kh-logo]'); if (!$el.length) return;
        var ids = $el.map(function () { return this.getAttribute('data-kh-logo'); }).get();
        nap(ids).then(function () {
            $el.each(function () {
                var id = String(this.getAttribute('data-kh-logo')).toLowerCase(), k = $.extend({ TenToChuc: this.getAttribute('data-kh-ten') || '' }, nho[id] || {});
                this.innerHTML = html(k, Number(this.getAttribute('data-kh-co')) || 32);
            });
        });
    }
    // Thu nhỏ ảnh ≤256px (giữ tỷ lệ), PNG nếu có trong suốt / SVG, còn lại JPEG — để lưu gọn trong DB
    function thuNho(file) {
        var d = $.Deferred();
        if (!/^image\//.test(file.type)) return d.reject('Chọn tệp ảnh (PNG, JPG, SVG…).').promise();
        var fr = new FileReader();
        fr.onload = function () {
            var img = new Image();
            img.onload = function () {
                var s = Math.min(1, 256 / Math.max(img.width || 256, img.height || 256)), cv = document.createElement('canvas');
                cv.width = Math.max(1, Math.round((img.width || 256) * s)); cv.height = Math.max(1, Math.round((img.height || 256) * s));
                cv.getContext('2d').drawImage(img, 0, 0, cv.width, cv.height);
                var png = cv.toDataURL('image/png'), jpg = /png|svg|gif|webp/.test(file.type) ? null : cv.toDataURL('image/jpeg', 0.85);
                d.resolve(jpg && jpg.length < png.length ? jpg : png);
            };
            img.onerror = function () { d.reject('Không đọc được ảnh.'); };
            img.src = fr.result;
        };
        fr.onerror = function () { d.reject('Không đọc được tệp.'); };
        fr.readAsDataURL(file);
        return d.promise();
    }
    function sua(id, ten, xong) {
        var key = String(id).toLowerCase();
        nap([id]).then(function () {
            var k = $.extend({ TenToChuc: ten }, nho[key] || {}), logo = k.Logo || null, xoa = false;
            $('#sbKhLogoDlg').remove();
            var h = $('<div id="sbKhLogoDlg" style="position:fixed;inset:0;z-index:20000;background:rgba(0,0,0,.35);display:flex;align-items:center;justify-content:center">' +
                '<div style="background:var(--bg-card, #fff);border-radius:10px;padding:18px 20px;width:min(480px,94vw);box-shadow:0 10px 40px rgba(0,0,0,.25)">' +
                '<h5 style="margin:0 0 4px">Logo khách hàng</h5><div class="l-ten" style="color:var(--color-label, #666);margin-bottom:12px"></div>' +
                '<div style="display:flex;gap:14px;align-items:center"><div class="l-xem"></div>' +
                '<div style="flex:1"><label class="btn btn-light btn-sm" style="margin:0">Chọn ảnh…<input type="file" accept="image/*" class="l-tep" hidden></label> ' +
                '<button type="button" class="btn btn-light btn-sm l-bo">Bỏ logo</button>' +
                '<div style="font-size:12px;color:var(--text-muted, #888);margin-top:6px">Ảnh tự thu nhỏ còn tối đa 256px. Có thể kéo thả hoặc dán (Ctrl+V) ảnh vào khung này.</div></div></div>' +
                '<label style="font-weight:600;margin-top:12px">Tên đơn vị hiển thị <small class="text-muted">(khi chưa có logo; ≤4 ký tự thì dùng làm chữ viết tắt)</small></label>' +
                '<input class="form-control l-tat" maxlength="200" placeholder="VD: STP Đồng Nai hoặc STP">' +
                '<div class="l-loi text-danger" style="font-size:13px;margin-top:6px"></div>' +
                '<div style="text-align:right;margin-top:14px"><button type="button" class="btn btn-light l-huy">Huỷ</button> <button type="button" class="btn btn-primary l-ok">Lưu</button></div></div></div>');
            h.find('.l-ten').text(ten || k.TenToChuc || ''); h.find('.l-tat').val(k.TenVietTat || '');
            function ve() { h.find('.l-xem').html(html({ Logo: xoa ? null : logo, TenVietTat: h.find('.l-tat').val(), TenToChuc: ten || k.TenToChuc }, 72)); }
            function nhan(f) { if (!f) return; thuNho(f).then(function (u) { logo = u; xoa = false; h.find('.l-loi').text(''); ve(); }, function (m) { h.find('.l-loi').text(m); }); }
            h.find('.l-tep').on('change', function () { nhan(this.files && this.files[0]); });
            h.on('dragover', function (ev) { ev.preventDefault(); }).on('drop', function (ev) { ev.preventDefault(); var f = ev.originalEvent.dataTransfer && ev.originalEvent.dataTransfer.files[0]; nhan(f); });
            h.on('paste', function (ev) { var it = (ev.originalEvent.clipboardData || {}).items || []; for (var i = 0; i < it.length; i++) if (/^image\//.test(it[i].type)) { nhan(it[i].getAsFile()); break; } });
            h.find('.l-bo').on('click', function () { logo = null; xoa = true; ve(); });
            h.find('.l-tat').on('input', ve);
            h.find('.l-huy').on('click', function () { h.remove(); });
            h.find('.l-ok').on('click', function () {
                var b = $(this).prop('disabled', true);
                $.post(URL_LUU, { id: id, logo: xoa ? '' : (logo !== k.Logo ? logo : ''), tenVietTat: h.find('.l-tat').val(), xoaLogo: xoa }).done(function (r) {
                    if (r && r.IsSuccess) {
                        nho[key] = (xoa || !logo) && !h.find('.l-tat').val().trim() ? null : { Id: id, TenToChuc: ten || k.TenToChuc, Logo: xoa ? null : logo, TenVietTat: h.find('.l-tat').val().trim() || null };
                        h.remove(); if (xong) xong(nho[key]);
                    } else { h.find('.l-loi').text((r && r.Message) || 'Không lưu được.'); b.prop('disabled', false); }
                }).fail(function () { h.find('.l-loi').text('Chưa gọi được máy chủ.'); b.prop('disabled', false); });
            });
            $('body').append(h); ve();
        });
    }
    // Thẻ dự án: [data-da-kh="<Id dự án>"] → logo/huy hiệu khách; [data-da-kh-ten="<Id dự án>"] → tên khách
    function ganDuAn($v) {
        var $el = $($v || document).find('[data-da-kh],[data-da-kh-ten]'); if (!$el.length) return;
        var ids = {}; $el.each(function () { ids[String(this.getAttribute('data-da-kh') || this.getAttribute('data-da-kh-ten')).toLowerCase()] = 1; });
        $.post('/ChuDauTu/LogoTheoDuAn', { ids: Object.keys(ids).join(',') }).done(function (r) {
            var m = {}; ((r && r.Data) || []).forEach(function (x) { m[String(x.DuAnId).toLowerCase()] = x; if (x.Logo || x.TenVietTat) nho[String(x.ChuDauTuId).toLowerCase()] = { Id: x.ChuDauTuId, TenToChuc: x.TenToChuc, Logo: x.Logo, TenVietTat: x.TenVietTat }; });
            $el.each(function () {
                var k = m[String(this.getAttribute('data-da-kh') || this.getAttribute('data-da-kh-ten')).toLowerCase()];
                if (!k) return;
                if (this.hasAttribute('data-da-kh')) this.innerHTML = html(k, Number(this.getAttribute('data-kh-co')) || 28);
                else { this.textContent = k.TenToChuc || ''; this.title = k.TenToChuc || ''; }
            });
        });
    }
    w.SBKhLogo = { html: html, nap: nap, gan: gan, ganDuAn: ganDuAn, sua: sua, xoaNho: function (id) { if (id) delete nho[String(id).toLowerCase()]; else nho = {}; } };
})(window, window.jQuery);

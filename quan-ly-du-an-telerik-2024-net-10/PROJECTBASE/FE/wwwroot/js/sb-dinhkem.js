/* QLDA Phase 7 - Panel đính kèm dùng chung (polymorphic RefId/RefType).
   Dùng bởi sb-duantaichinh-app / sb-duantiendo-app trong sheet sửa bản ghi đã có.
   API: SBDinhKem.panel(containerEl, refType, refId) -> render + nạp danh sách.
   Gọi action FE /QuanLyDuAn/DinhKem_{GetList,Save,Delete}. Lưu metadata (tên + URL);
   upload nhị phân dùng khối upload chung sẽ bổ sung sau. */
(function () {
  function post(action, obj) {
    var body = new URLSearchParams();
    Object.keys(obj || {}).forEach(function (k) { var v = obj[k]; if (v !== null && v !== undefined && v !== '') body.append(k, v); });
    return fetch('/QuanLyDuAn/' + action, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8', 'X-Requested-With': 'XMLHttpRequest' },
      body: body.toString()
    }).then(function (r) { return r.json(); }).then(function (j) {
      if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || 'Lỗi gọi máy chủ');
      return j ? j.Data : null;
    });
  }
  function kb(n) { return (n == null) ? '' : (n >= 1048576 ? (n / 1048576).toFixed(1) + ' MB' : Math.max(1, Math.round(n / 1024)) + ' KB'); }
  function extOf(name) { var i = (name || '').lastIndexOf('.'); return i >= 0 ? name.substring(i + 1).toLowerCase() : ''; }

  function panel(container, refType, refId) {
    if (!container || !refId) return;
    container.classList.add('full');
    container.innerHTML = '<label>📎 Tệp đính kèm</label>' +
      '<div data-dk-list style="display:flex;flex-direction:column;gap:6px;margin-bottom:8px"></div>' +
      '<div class="empty" data-dk-empty hidden style="padding:8px">Chưa có tệp đính kèm.</div>' +
      '<button type="button" class="btn sm" data-dk-add>+ Thêm tệp (URL)</button>';
    var list = container.querySelector('[data-dk-list]');
    var empty = container.querySelector('[data-dk-empty]');

    // 06/12/2026: thẻ tệp dùng chung (.sb-tep-the — biểu tượng màu / ảnh trang đầu · tên cắt «…» · loại · dung lượng), bấm thẻ = trình xem chung, nút xoá riêng
    var LOAI = [[/^pdf$/, 'pdf', 'file-pdf'], [/^(docx?|rtf|odt)$/, 'word', 'file-word'], [/^(xlsx?|xlsm|xlsb|csv|ods)$/, 'excel', 'file-excel'], [/^(pptx?|odp)$/, 'ppt', 'file-powerpoint'],
      [/^(jpe?g|jfif|png|gif|webp|bmp|heic|heif|svg|tiff?)$/, 'anh', 'file-image'], [/^(zip|rar|7z)$/, 'nen', 'file-archive'], [/^(mp4|mov|avi|mkv|webm)$/, 'video', 'file-video'], [/^(mp3|wav|m4a|ogg)$/, 'am', 'file-audio']];
    function E(v) { return String(v == null ? '' : v).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;'); }
    list.className = 'sb-tep-ds'; list.removeAttribute('style'); list.style.marginBottom = '8px';
    function render(rows) {
      rows = rows || []; empty.hidden = rows.length > 0; list.innerHTML = '';
      rows.forEach(function (r) {
        var name = r.TenFile || (r.Url || '').split(/[\\/]/).pop() || 'tệp', url = r.Url || '';
        var d = extOf(name) || extOf((url.split('?')[0]).split(/[\\/]/).pop()), l = ['', 'khac', 'file-alt'];
        for (var i = 0; i < LOAI.length; i++) if (LOAI[i][0].test(d)) { l = LOAI[i]; break; }
        var ngoai = /^(https?:)?\/\//i.test(url) && url.indexOf(location.origin) !== 0 && !(window.sbMayTep && url.indexOf(window.sbMayTep) === 0);
        var fe = url.charAt(0) === '/' && url.charAt(1) !== '/' || url.indexOf(location.origin) === 0, uAnh = url.indexOf(location.origin) === 0 ? url.slice(location.origin.length) : url;   // «/…» hoặc cùng miền = tệp FE, còn lại = đường dẫn máy chủ tệp BE
        var row = document.createElement('div'); row.className = 'sb-tep-o-xoa';
        row.innerHTML = '<a class="sb-tep-the" href="' + E(url || '#') + '" target="_blank" rel="noopener"' + (url ? ' data-sb-xem data-ten="' + E(name) + '"' : '') + ' title="Xem: ' + E(name) + '">' +
          '<span class="sbdk-ic" data-l="' + l[1] + '"><i class="fas fa-' + l[2] + '" aria-hidden="true"' + (url && !ngoai ? ' data-sb-tep="' + E(uAnh) + '" data-sb-tep-ten="' + E(name) + '" data-sb-tep-kt="' + (r.DoLon || 0) + '"' + (fe ? ' data-sb-tep-goc="FE"' : '') : '') + '></i></span>' +
          '<span class="sb-tep-the__chu"><b>' + E(name) + '</b><small>' + E((d || 'tệp').toUpperCase()) + (r.DoLon ? ' · ' + kb(r.DoLon) : '') + (ngoai ? ' · liên kết ngoài' : '') + '</small></span></a>' +
          '<button type="button" class="sb-tep-o-xoa__nut" title="Xoá tệp đính kèm" aria-label="Xoá tệp đính kèm"><i class="far fa-trash-alt" aria-hidden="true"></i></button>';
        row.querySelector('.sb-tep-o-xoa__nut').onclick = function () {
          if (!window.confirm('Xoá tệp «' + name + '» khỏi danh sách đính kèm?')) return;
          post('DinhKem_Delete', { Id: r.Id }).then(load).catch(function (e) { alert(e.message); });
        };
        list.appendChild(row);
      });
    }
    function load() { post('DinhKem_GetList', { RefId: refId, RefType: refType }).then(render).catch(function () { render([]); }); }

    container.querySelector('[data-dk-add]').onclick = function () {
      var url = window.prompt('Dán URL/đường dẫn tệp đính kèm:');
      if (!url) return;
      var ten = window.prompt('Tên hiển thị của tệp:', url.split('/').pop() || 'tệp') || (url.split('/').pop() || 'tệp');
      post('DinhKem_Save', { RefId: refId, RefType: refType, TenFile: ten, TenMoRong: extOf(ten), Url: url, TenTapTinFull: url }).then(load).catch(function (e) { alert(e.message); });
    };
    load();
  }

  window.SBDinhKem = { panel: panel };
})();

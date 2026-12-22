/* QLDA Phase 3 - Dự toán/BOQ + Nghiệm thu KL + Kế hoạch vốn/Giải ngân.
   KẾ THỪA khuôn Đấu thầu (sb-dauthau-app) + dùng CHUNG css sb-dauthau-app.css.
   Mount: SBDuAnTaiChinhApp.mount(hostEl, duAnId). Thiếu duAnId -> đọc $('#Id').val().
   Gọi action FE thật /QuanLyDuAn/{DuToan_*, NghiemThu_*, KeHoachVon_*, GiaiNgan_*}.
   Nối phân hệ: giải ngân/nghiệm thu gắn đợt thanh toán + hợp đồng (Phase 2),
   hạng mục nối chi tiết nghiệm thu; cần build backend C# (Visual Studio). */
(function () {
  var BASE = '/QuanLyDuAn/';
  function post(action, obj) {
    var body = new URLSearchParams();
    Object.keys(obj || {}).forEach(function (k) {
      var v = obj[k];
      if (v !== null && v !== undefined && v !== '') body.append(k, v);
    });
    return fetch(BASE + action, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8', 'X-Requested-With': 'XMLHttpRequest' },
      body: body.toString()
    }).then(function (r) { return r.json(); }).then(function (j) {
      if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || 'Lỗi gọi máy chủ');
      return j ? j.Data : null;
    });
  }

  var LOAI_DT = { 1: 'Dự toán', 2: 'Dự thầu', 3: 'Điều chỉnh' };
  var ST_DT = { 1: ['Lập', ''], 2: ['Trình duyệt', 'w'], 3: ['Đã duyệt', 'g'], 4: ['Điều chỉnh', 'w'] };
  var ST_NT = { 1: ['Lập', ''], 2: ['Đã nghiệm thu', 'g'], 3: ['Đã thanh toán', 'g'] };
  var EDIT = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg>';
  var DELI = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M4 7h16M9 7V5h6v2M6 7l1 13h10l1-13"/></svg>';

  // [key, label, type, cls?, required?, options?]
  var F = {
    dutoan: [['SoHieu', 'Số hiệu', 'text'], ['TenDuToan', 'Tên dự toán', 'text', 'full', true],
      ['LoaiDuToan', 'Loại', 'sel', null, false, LOAI_DT], ['TongGiaTri', 'Tổng giá trị (₫)', 'num'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Lập', 2: 'Trình duyệt', 3: 'Đã duyệt', 4: 'Điều chỉnh' }],
      ['NgayLap', 'Ngày lập', 'date'], ['GhiChu', 'Ghi chú', 'ta', 'full']],
    hangmuc: [['STT', 'STT', 'text'], ['MaHieu', 'Mã hiệu', 'text'], ['NoiDungCongViec', 'Nội dung công việc', 'text', 'full', true],
      ['DVT', 'ĐVT', 'text'], ['KhoiLuong', 'Khối lượng', 'num'], ['DonGiaVatLieu', 'ĐG vật liệu', 'num'],
      ['DonGiaNhanCong', 'ĐG nhân công', 'num'], ['DonGiaMay', 'ĐG máy', 'num'],
      ['DonGia', 'Đơn giá (bỏ trống = tự tính)', 'num'], ['ThanhTien', 'Thành tiền (bỏ trống = tự tính)', 'num'],
      ['IsNhom', 'Dòng nhóm/chương', 'chk'], ['GhiChu', 'Ghi chú', 'ta', 'full']],
    nghiemthu: [['SoBienBan', 'Số biên bản', 'text'], ['TenDot', 'Tên đợt', 'text', 'full'],
      ['NgayNghiemThu', 'Ngày nghiệm thu', 'date'], ['TongGiaTri', 'Tổng giá trị (₫)', 'num'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Lập', 2: 'Đã nghiệm thu', 3: 'Đã thanh toán' }],
      ['GhiChu', 'Ghi chú', 'ta', 'full']],
    chitiet: [['NoiDungCongViec', 'Nội dung công việc', 'text', 'full', true], ['DVT', 'ĐVT', 'text'],
      ['KhoiLuongHopDong', 'KL hợp đồng', 'num'], ['KhoiLuongLuyKeTruoc', 'KL lũy kế trước', 'num'],
      ['KhoiLuongKyNay', 'KL kỳ này', 'num'], ['DonGia', 'Đơn giá', 'num'],
      ['ThanhTienKyNay', 'Thành tiền kỳ này (bỏ trống = tự tính)', 'num'], ['GhiChu', 'Ghi chú', 'ta', 'full']],
    kehoachvon: [['Nam', 'Năm', 'num'], ['NguonVon', 'Nguồn vốn', 'text', 'full'],
      ['SoVonKeHoach', 'Vốn kế hoạch (₫)', 'num'], ['SoVonDaBoTri', 'Vốn đã bố trí (₫)', 'num'], ['GhiChu', 'Ghi chú', 'ta', 'full']],
    giaingan: [['KeHoachVonId', 'Thuộc kế hoạch vốn', 'sel', null, false, 'kehoachvon'],
      ['NgayGiaiNgan', 'Ngày giải ngân', 'date'], ['SoTien', 'Số tiền (₫)', 'num'],
      ['NguonVon', 'Nguồn vốn', 'text'], ['ChungTu', 'Chứng từ', 'text'], ['GhiChu', 'Ghi chú', 'ta', 'full']]
  };
  var NUM = { LoaiDuToan: 1, TongGiaTri: 1, TrangThai: 1, Nam: 1, SoVonKeHoach: 1, SoVonDaBoTri: 1, SoTien: 1,
    KhoiLuong: 1, DonGiaVatLieu: 1, DonGiaNhanCong: 1, DonGiaMay: 1, DonGia: 1, ThanhTien: 1,
    KhoiLuongHopDong: 1, KhoiLuongLuyKeTruoc: 1, KhoiLuongKyNay: 1, ThanhTienKyNay: 1 };
  var SAVE_ACT = { dutoan: 'DuToan_Save', hangmuc: 'DuToan_HangMuc_Save', nghiemthu: 'NghiemThu_Save', chitiet: 'NghiemThu_ChiTiet_Save', kehoachvon: 'KeHoachVon_Save', giaingan: 'GiaiNgan_Save' };
  var DEL_ACT = { dutoan: 'DuToan_Delete', hangmuc: 'DuToan_HangMuc_Delete', nghiemthu: 'NghiemThu_Delete', chitiet: 'NghiemThu_ChiTiet_Delete', kehoachvon: 'KeHoachVon_Delete', giaingan: 'GiaiNgan_Delete' };
  var LIST_ACT = { dutoan: 'DuToan_GetList', hangmuc: 'DuToan_HangMuc_GetList', nghiemthu: 'NghiemThu_GetList', chitiet: 'NghiemThu_ChiTiet_GetList', kehoachvon: 'KeHoachVon_GetList', giaingan: 'GiaiNgan_GetList' };

  function vnd(n) { return (n === null || n === undefined) ? '—' : Number(n).toLocaleString('vi-VN') + ' ₫'; }
  function num(n) { return (n === null || n === undefined) ? '—' : Number(n).toLocaleString('vi-VN'); }
  function dmy(s) { return s ? String(s).substring(0, 10).split('-').reverse().join('/') : '—'; }
  function el(t, c) { var e = document.createElement(t); if (c) e.className = c; return e; }

  function App(host, duAnId) {
    var DT = null, NT = null, vonList = [];
    host.classList.add('sbdt');
    host.innerHTML =
      '<div class="sum" data-strip></div>' +
      '<div class="sec" data-s="dt"><div class="sec-h"><span class="step">1</span><b>Dự toán &amp; BOQ</b><span class="n" data-n="dt"></span>' +
      '<button class="btn primary sm" data-add="dutoan">+ Dự toán</button></div><div class="sec-b"><div class="cards" data-l="dutoan"></div><div class="empty" data-e="dutoan" hidden>Chưa có dự toán. Bấm “+ Dự toán”.</div>' +
      '<div data-sub="hangmuc" hidden><div style="display:flex;align-items:center;gap:9px;margin:14px 0 6px"><b style="font-size:.9rem">Hạng mục / BOQ</b><span class="n" data-n="hangmuc" style="margin-left:4px"></span><button class="btn sm" data-add="hangmuc" style="margin-left:auto">+ Hạng mục</button></div><div class="cards" data-l="hangmuc"></div><div class="empty" data-e="hangmuc" hidden>Chưa có hạng mục.</div></div></div></div>' +
      '<div class="sec" data-s="nt"><div class="sec-h"><span class="step">2</span><b>Nghiệm thu khối lượng</b><span class="n" data-n="nt"></span>' +
      '<button class="btn primary sm" data-add="nghiemthu">+ Phiếu NT</button></div><div class="sec-b"><div class="cards" data-l="nghiemthu"></div><div class="empty" data-e="nghiemthu" hidden>Chưa có phiếu nghiệm thu.</div>' +
      '<div data-sub="chitiet" hidden><div style="display:flex;align-items:center;gap:9px;margin:14px 0 6px"><b style="font-size:.9rem">Chi tiết khối lượng</b><span class="n" data-n="chitiet" style="margin-left:4px"></span><button class="btn sm" data-add="chitiet" style="margin-left:auto">+ Chi tiết</button></div><div class="cards" data-l="chitiet"></div><div class="empty" data-e="chitiet" hidden>Chưa có chi tiết.</div></div></div></div>' +
      '<div class="sec" data-s="von"><div class="sec-h"><span class="step">3</span><b>Kế hoạch vốn &amp; Giải ngân</b><span class="n" data-n="von"></span>' +
      '<button class="btn primary sm" data-add="kehoachvon">+ Kế hoạch vốn</button></div><div class="sec-b"><div class="cards" data-l="kehoachvon"></div><div class="empty" data-e="kehoachvon" hidden>Chưa có kế hoạch vốn.</div>' +
      '<div style="display:flex;align-items:center;gap:9px;margin:14px 0 6px"><b style="font-size:.9rem">Giải ngân</b><span class="n" data-n="giaingan" style="margin-left:4px"></span><button class="btn sm" data-add="giaingan" style="margin-left:auto">+ Giải ngân</button></div><div class="cards" data-l="giaingan"></div><div class="empty" data-e="giaingan" hidden>Chưa có giải ngân.</div>' +
      '<div class="sbdt-drop" style="margin-top:14px">🔗 Dải trên đối chiếu dự toán · giải ngân · chi phí thực chi (lấy từ phân hệ Chi phí dự án). Giải ngân/nghiệm thu nối đợt thanh toán &amp; hợp đồng ở tab “Đấu thầu &amp; HĐ”.</div></div></div>';
    var ov = el('div', 'sbdt-ov'); ov.innerHTML = '<form class="sheet" onsubmit="return false"><div class="sheet-h"><b data-title></b><button class="ic" type="button" data-x>✕</button></div><div class="sheet-b" data-body></div><div class="sheet-f"><button class="btn" type="button" data-cancel>Hủy</button><button class="btn primary" type="button" data-save>Lưu</button></div></form>';
    document.body.appendChild(ov);
    var toast = el('div', 'sbdt-toast'); document.body.appendChild(toast);
    function msg(m) { toast.textContent = m; toast.classList.add('on'); setTimeout(function () { toast.classList.remove('on'); }, 1900); }
    var $ = function (s) { return host.querySelector(s); };

    // ---- dải đối chiếu tài chính (nối chi phí thực chi sẵn có) ----
    var S = { dt: 0, nt: 0, von: 0, gn: 0, cp: null }; // cp=null: chưa tải xong chi phí tự chi
    function sum(rows, k) { return (rows || []).reduce(function (s, r) { return s + (Number(r[k]) || 0); }, 0); }
    // Gọi endpoint chi phí thực chi SẴN CÓ /ChiPhiDuAn/GetListTuChi (trả { Total, Data, TongTien }).
    function fetchChiPhiThucChi() {
      var body = new URLSearchParams(); body.append('page', '1'); body.append('pageSize', '1'); body.append('DuAnId', duAnId);
      fetch('/ChiPhiDuAn/GetListTuChi', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8', 'X-Requested-With': 'XMLHttpRequest' }, body: body.toString() })
        .then(function (r) { return r.json(); })
        .then(function (j) { S.cp = (j && j.TongTien != null) ? Number(j.TongTien) : null; paintStrip(); })
        .catch(function () { S.cp = null; paintStrip(); });
    }
    function tile(label, val, tone) { return '<div class="t"><small>' + label + '</small><b' + (tone ? ' style="color:' + tone + '"' : '') + '>' + val + '</b></div>'; }
    function paintStrip() {
      var strip = $('[data-strip]'); if (!strip) return;
      var tienDo = S.dt > 0 && S.cp != null ? Math.round(S.cp / S.dt * 100) : null; // chi thực chi / dự toán
      var conLai = S.von - S.gn; // vốn kế hoạch còn lại sau giải ngân
      strip.innerHTML =
        tile('Tổng dự toán', vnd(S.dt)) +
        tile('Nghiệm thu luỹ kế', vnd(S.nt)) +
        tile('Kế hoạch vốn', vnd(S.von)) +
        tile('Đã giải ngân', vnd(S.gn), 'var(--ok)') +
        tile('Chi phí thực chi', S.cp == null ? '—' : vnd(S.cp), 'var(--warn)') +
        tile('Vốn còn lại', vnd(conLai), conLai < 0 ? 'var(--danger)' : null) +
        tile('Thực chi / dự toán', tienDo == null ? '—' : tienDo + '%', tienDo != null && tienDo > 100 ? 'var(--danger)' : null);
    }

    function pill(map, v) { var s = map[v] || ['', '']; return '<span class="pill ' + s[1] + '">' + (s[0] || '—') + '</span>'; }
    function acts() { return '<div class="rowacts"><button class="ic ed">' + EDIT + '</button><button class="ic rm">' + DELI + '</button></div>'; }

    // ---- 1) DỰ TOÁN + BOQ ----
    function loadDuToan() {
      post(LIST_ACT.dutoan, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; $('[data-n="dt"]').textContent = rows.length + ' dự toán'; $('[data-e="dutoan"]').hidden = rows.length > 0;
        S.dt = sum(rows, 'TongGiaTri'); paintStrip();
        var L = $('[data-l="dutoan"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card' + (DT && DT.Id === r.Id ? ' sel' : ''));
          c.innerHTML = pill(ST_DT, r.TrangThai) + '<div class="t">' + (r.TenDuToan || '') + '</div>' +
            '<div class="kv"><span>' + (r.SoHieu || '') + '</span><span>Loại: <b>' + (LOAI_DT[r.LoaiDuToan] || '—') + '</b></span><span>Giá trị: <b>' + vnd(r.TongGiaTri) + '</b></span><span>Lập: <b>' + dmy(r.NgayLap) + '</b></span></div>' + acts();
          c.onclick = function (e) { if (e.target.closest('.ic')) return; DT = r; loadDuToan(); openHangMuc(); };
          c.querySelector('.ed').onclick = function () { edit('dutoan', r); };
          c.querySelector('.rm').onclick = function () { del('dutoan', r, loadDuToan); };
          L.appendChild(c);
        });
        if (DT && !rows.some(function (r) { return r.Id === DT.Id; })) { DT = null; $('[data-sub="hangmuc"]').hidden = true; }
      }).catch(function (e) { msg(e.message); });
    }
    function openHangMuc() { $('[data-sub="hangmuc"]').hidden = false; $('[data-add="hangmuc"]').disabled = false; loadHangMuc(); }
    function loadHangMuc() {
      post(LIST_ACT.hangmuc, { ParentId: DT.Id }).then(function (rows) {
        rows = rows || []; $('[data-n="hangmuc"]').textContent = rows.length + ' dòng'; $('[data-e="hangmuc"]').hidden = rows.length > 0;
        var L = $('[data-l="hangmuc"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = (r.IsNhom ? '<span class="pill w">Nhóm</span>' : '') + '<div class="t">' + (r.STT ? r.STT + '. ' : '') + (r.NoiDungCongViec || '') + '</div>' +
            '<div class="kv"><span>' + (r.MaHieu || '') + '</span><span>' + num(r.KhoiLuong) + ' ' + (r.DVT || '') + '</span><span>ĐG: <b>' + num(r.DonGia) + '</b></span><span>TT: <b>' + vnd(r.ThanhTien) + '</b></span></div>' + acts();
          c.querySelector('.ed').onclick = function () { edit('hangmuc', r); };
          c.querySelector('.rm').onclick = function () { del('hangmuc', r, loadHangMuc); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // ---- 2) NGHIỆM THU + CHI TIẾT ----
    function loadNghiemThu() {
      post(LIST_ACT.nghiemthu, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; $('[data-n="nt"]').textContent = rows.length + ' phiếu'; $('[data-e="nghiemthu"]').hidden = rows.length > 0;
        S.nt = sum(rows, 'TongGiaTri'); paintStrip();
        var L = $('[data-l="nghiemthu"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card' + (NT && NT.Id === r.Id ? ' sel' : ''));
          c.innerHTML = pill(ST_NT, r.TrangThai) + '<div class="t">' + (r.SoBienBan || '(chưa số BB)') + (r.TenDot ? ' — ' + r.TenDot : '') + '</div>' +
            '<div class="kv"><span>NT: <b>' + dmy(r.NgayNghiemThu) + '</b></span><span>Giá trị: <b>' + vnd(r.TongGiaTri) + '</b></span></div>' + acts();
          c.onclick = function (e) { if (e.target.closest('.ic')) return; NT = r; loadNghiemThu(); openChiTiet(); };
          c.querySelector('.ed').onclick = function () { edit('nghiemthu', r); };
          c.querySelector('.rm').onclick = function () { del('nghiemthu', r, loadNghiemThu); };
          L.appendChild(c);
        });
        if (NT && !rows.some(function (r) { return r.Id === NT.Id; })) { NT = null; $('[data-sub="chitiet"]').hidden = true; }
      }).catch(function (e) { msg(e.message); });
    }
    function openChiTiet() { $('[data-sub="chitiet"]').hidden = false; $('[data-add="chitiet"]').disabled = false; loadChiTiet(); }
    function loadChiTiet() {
      post(LIST_ACT.chitiet, { ParentId: NT.Id }).then(function (rows) {
        rows = rows || []; $('[data-n="chitiet"]').textContent = rows.length + ' dòng'; $('[data-e="chitiet"]').hidden = rows.length > 0;
        var L = $('[data-l="chitiet"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = '<div class="t">' + (r.NoiDungCongViec || '') + '</div>' +
            '<div class="kv"><span>KL kỳ này: <b>' + num(r.KhoiLuongKyNay) + ' ' + (r.DVT || '') + '</b></span><span>ĐG: <b>' + num(r.DonGia) + '</b></span><span>TT kỳ này: <b>' + vnd(r.ThanhTienKyNay) + '</b></span></div>' + acts();
          c.querySelector('.ed').onclick = function () { edit('chitiet', r); };
          c.querySelector('.rm').onclick = function () { del('chitiet', r, loadChiTiet); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // ---- 3) KẾ HOẠCH VỐN + GIẢI NGÂN ----
    function loadKeHoachVon() {
      post(LIST_ACT.kehoachvon, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; vonList = rows; $('[data-n="von"]').textContent = rows.length + ' kế hoạch'; $('[data-e="kehoachvon"]').hidden = rows.length > 0;
        S.von = sum(rows, 'SoVonKeHoach'); paintStrip();
        var L = $('[data-l="kehoachvon"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = '<span class="pill">' + (r.Nam || '—') + '</span><div class="t">' + (r.NguonVon || 'Nguồn vốn') + '</div>' +
            '<div class="kv"><span>KH: <b>' + vnd(r.SoVonKeHoach) + '</b></span><span>Đã bố trí: <b>' + vnd(r.SoVonDaBoTri) + '</b></span></div>' + acts();
          c.querySelector('.ed').onclick = function () { edit('kehoachvon', r); };
          c.querySelector('.rm').onclick = function () { del('kehoachvon', r, function () { loadKeHoachVon(); loadGiaiNgan(); }); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }
    function loadGiaiNgan() {
      post(LIST_ACT.giaingan, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; $('[data-n="giaingan"]').textContent = rows.length + ' lần'; $('[data-e="giaingan"]').hidden = rows.length > 0;
        var tong = rows.reduce(function (s, r) { return s + (Number(r.SoTien) || 0); }, 0);
        S.gn = tong; paintStrip();
        if (rows.length) $('[data-n="giaingan"]').textContent = rows.length + ' lần · ' + vnd(tong);
        var L = $('[data-l="giaingan"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var kh = vonList.filter(function (v) { return v.Id === r.KeHoachVonId; })[0];
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = '<div class="t">' + vnd(r.SoTien) + (r.ChungTu ? ' · ' + r.ChungTu : '') + '</div>' +
            '<div class="kv"><span>Ngày: <b>' + dmy(r.NgayGiaiNgan) + '</b></span><span>Nguồn: <b>' + (r.NguonVon || '—') + '</b></span>' + (kh ? '<span>KH vốn: <b>' + (kh.Nam || '') + ' ' + (kh.NguonVon || '') + '</b></span>' : '') + '</div>' + acts();
          c.querySelector('.ed').onclick = function () { edit('giaingan', r); };
          c.querySelector('.rm').onclick = function () { del('giaingan', r, loadGiaiNgan); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // ---- form dùng chung ----
    function fieldHtml(f) {
      var k = f[0], lab = f[1], ty = f[2], cls = f[3], req = f[4], opt = f[5], id = 'ftc_' + k, w = cls === 'full' ? ' full' : '';
      if (ty === 'sel') {
        var o = opt === 'kehoachvon' ? vonList.map(function (x) { return [x.Id, (x.Nam || '') + ' · ' + (x.NguonVon || '')]; }) : Object.keys(opt).map(function (v) { return [v, opt[v]]; });
        return '<div class="' + w + '"><label>' + lab + '</label><select id="' + id + '"><option value="">—</option>' + o.map(function (p) { return '<option value="' + p[0] + '">' + p[1] + '</option>'; }).join('') + '</select></div>';
      }
      if (ty === 'ta') return '<div class="' + w + '"><label>' + lab + '</label><textarea id="' + id + '"></textarea></div>';
      if (ty === 'chk') return '<div class="' + w + '" style="display:flex;align-items:center;gap:8px;padding-top:18px"><input type="checkbox" id="' + id + '" style="width:auto;min-height:auto"><label style="margin:0">' + lab + '</label></div>';
      var t = ty === 'num' ? 'number' : ty === 'date' ? 'date' : 'text';
      return '<div class="' + w + '"><label>' + lab + (req ? ' *' : '') + '</label><input type="' + t + '" id="' + id + '"></div>';
    }
    var curEnt = null, curRow = null, curReload = null;
    var RELOAD = { dutoan: function () { loadDuToan(); }, hangmuc: function () { loadHangMuc(); }, nghiemthu: function () { loadNghiemThu(); }, chitiet: function () { loadChiTiet(); }, kehoachvon: function () { loadKeHoachVon(); }, giaingan: function () { loadGiaiNgan(); } };
    var NAMES = { dutoan: 'dự toán', hangmuc: 'hạng mục', nghiemthu: 'phiếu nghiệm thu', chitiet: 'chi tiết KL', kehoachvon: 'kế hoạch vốn', giaingan: 'giải ngân' };
    var RT = { dutoan: 'DUTOAN', hangmuc: 'HANGMUC', nghiemthu: 'NGHIEMTHU', chitiet: 'CHITIET_NT', kehoachvon: 'KEHOACHVON', giaingan: 'GIAINGAN' };
    function closeSheet() { ov.classList.remove('open'); ov.querySelector('[data-save]').textContent = 'Lưu'; }
    function edit(ent, row) {
      curEnt = ent; curRow = row; curReload = RELOAD[ent];
      ov.querySelector('[data-title]').textContent = (row ? 'Sửa ' : 'Thêm ') + NAMES[ent];
      ov.querySelector('[data-body]').innerHTML = F[ent].map(fieldHtml).join('');
      F[ent].forEach(function (f) {
        var k = f[0], ty = f[2], e = document.getElementById('ftc_' + k); if (!e) return; var v = row ? row[k] : null;
        if (ty === 'chk') e.checked = !!v; else if (ty === 'date') e.value = v ? String(v).substring(0, 10) : ''; else e.value = (v == null ? '' : v);
      });
      // đính kèm dùng chung (RefId/RefType) - chỉ với bản ghi đã lưu
      if (row && row.Id && window.SBDinhKem && RT[ent]) {
        var dk = document.createElement('div'); dk.className = 'full'; ov.querySelector('[data-body]').appendChild(dk);
        window.SBDinhKem.panel(dk, RT[ent], row.Id);
      }
      ov.querySelector('[data-save]').textContent = 'Lưu'; ov.querySelector('[data-save]').onclick = save; ov.classList.add('open');
    }
    function save() {
      var b = { Ent: curEnt, Id: curRow ? curRow.Id : '', DuAnId: duAnId };
      if (curEnt === 'hangmuc') b.DuToanId = DT.Id;
      if (curEnt === 'chitiet') b.NghiemThuId = NT.Id;
      F[curEnt].forEach(function (f) {
        var k = f[0], ty = f[2], e = document.getElementById('ftc_' + k); if (!e) return;
        var v = ty === 'chk' ? (e.checked ? 'true' : 'false') : (e.value === '' ? null : e.value);
        if (v !== null && NUM[k]) v = Number(v); b[k] = v;
      });
      if (curEnt === 'dutoan' && !b.TenDuToan) { msg('Nhập tên dự toán'); return; }
      if ((curEnt === 'hangmuc' || curEnt === 'chitiet') && !b.NoiDungCongViec) { msg('Nhập nội dung công việc'); return; }
      post(SAVE_ACT[curEnt], b).then(function () { closeSheet(); msg('Đã lưu'); if (curReload) curReload(); }).catch(function (e) { msg('Lỗi: ' + e.message); });
    }
    function del(ent, row, reload) {
      ov.querySelector('[data-title]').textContent = 'Xóa?';
      ov.querySelector('[data-body]').innerHTML = '<div class="full" style="color:var(--mut)">Xóa mục này (đánh dấu đã xóa)? Không thể hoàn tác.</div>';
      var sv = ov.querySelector('[data-save]'); sv.textContent = 'Xóa'; ov.classList.add('open');
      sv.onclick = function () { post(DEL_ACT[ent], { Ent: ent, Id: row.Id }).then(function () { closeSheet(); msg('Đã xóa'); if (reload) reload(); }).catch(function (e) { msg('Lỗi: ' + e.message); }); };
    }
    host.querySelectorAll('[data-add]').forEach(function (btn) { btn.onclick = function () { edit(btn.getAttribute('data-add'), null); }; });
    ov.querySelector('[data-x]').onclick = closeSheet; ov.querySelector('[data-cancel]').onclick = closeSheet;
    ov.onclick = function (e) { if (e.target === ov) closeSheet(); };

    // init
    paintStrip(); fetchChiPhiThucChi();
    loadDuToan(); loadNghiemThu(); loadKeHoachVon(); loadGiaiNgan();
  }

  window.SBDuAnTaiChinhApp = {
    mount: function (host, duAnId) {
      if (typeof host === 'string') host = document.querySelector(host);
      if (!host) return;
      if (!duAnId) { var idEl = document.getElementById('Id'); duAnId = idEl ? idEl.value : ''; }
      if (!duAnId) { host.innerHTML = '<div class="sbdt"><div class="empty">Chưa xác định dự án (thiếu DuAnId).</div></div>'; return; }
      App(host, duAnId);
    }
  };
})();

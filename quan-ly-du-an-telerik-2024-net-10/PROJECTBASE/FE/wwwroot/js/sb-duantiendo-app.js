/* QLDA Phase 4+5 - Tiến độ/Gantt + Hồ sơ pháp lý + Nhật ký + Rủi ro.
   KẾ THỪA khuôn sb-duantaichinh-app + dùng CHUNG css sb-dauthau-app.css.
   Mount: SBDuAnTienDoApp.mount(hostEl, duAnId). Thiếu duAnId -> đọc $('#Id').val().
   Gọi action FE thật /QuanLyDuAn/{TienDo_*, TienDo_PhuThuoc_*, HoSo_*, NhatKy_*, RuiRo_*}.
   Cần build backend C# (Visual Studio). */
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

  var ST_TD = { 1: ['Chưa bắt đầu', ''], 2: ['Đang làm', 'w'], 3: ['Hoàn thành', 'g'], 4: ['Trễ', 'd'] };
  var LPT = { 1: 'FS (xong→bắt đầu)', 2: 'SS (cùng bắt đầu)', 3: 'FF (cùng kết thúc)', 4: 'SF' };
  var LPT_S = { 1: 'FS', 2: 'SS', 3: 'FF', 4: 'SF' };
  var LOAI_HS = { 1: 'Chủ trương ĐT', 2: 'QĐ đầu tư', 3: 'Phê duyệt dự án', 4: 'Phê duyệt KHLCNT', 5: 'Giấy phép XD', 6: 'ĐTM', 7: 'Thiết kế-dự toán', 8: 'Khác' };
  var ST_HS = { 1: ['Chưa có', 'd'], 2: ['Đang làm', 'w'], 3: ['Đã có/Hợp lệ', 'g'], 4: ['Hết hạn', 'd'] };
  var ST_NK = { 1: ['Nháp', ''], 2: ['Đã ghi', 'w'], 3: ['Đã duyệt', 'g'] };
  var LOAI_RR = { 1: 'Rủi ro', 2: 'Vấn đề' };
  var MUC = { 1: 'Thấp', 2: 'TB', 3: 'Cao' };
  var ST_RR = { 1: ['Mới', 'w'], 2: ['Đang xử lý', 'w'], 3: ['Đã đóng', 'g'] };
  var EDIT = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg>';
  var DELI = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M4 7h16M9 7V5h6v2M6 7l1 13h10l1-13"/></svg>';

  var F = {
    tiendo: [['STT', 'STT', 'text'], ['MaWBS', 'Mã WBS', 'text'], ['TenCongViec', 'Tên công việc', 'text', 'full', true],
      ['ParentId', 'Thuộc nhóm (WBS cha)', 'sel', 'full', false, 'tiendo'],
      ['IsNhom', 'Dòng nhóm/tổng', 'chk'], ['IsMoc', 'Mốc (milestone)', 'chk'],
      ['KeHoach_TuNgay', 'KH bắt đầu', 'date'], ['KeHoach_DenNgay', 'KH kết thúc', 'date'],
      ['ThucTe_TuNgay', 'TT bắt đầu', 'date'], ['ThucTe_DenNgay', 'TT kết thúc', 'date'],
      ['PhanTramHoanThanh', '% hoàn thành', 'num'], ['TrongSo', 'Trọng số (%)', 'num'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Chưa bắt đầu', 2: 'Đang làm', 3: 'Hoàn thành', 4: 'Trễ' }],
      ['GhiChu', 'Ghi chú', 'ta', 'full']],
    phuthuoc: [['TienDoTruocId', 'Công tác trước', 'sel', 'full', true, 'tiendo'],
      ['LoaiPhuThuoc', 'Loại phụ thuộc', 'sel', null, false, LPT], ['DoTreNgay', 'Độ trễ (ngày, + trễ / - sớm)', 'num']],
    hoso: [['LoaiHoSo', 'Loại hồ sơ', 'sel', null, false, LOAI_HS], ['TenHoSo', 'Tên hồ sơ', 'text', 'full', true],
      ['SoVanBan', 'Số văn bản', 'text'], ['NgayBanHanh', 'Ngày ban hành', 'date'],
      ['CoQuanBanHanh', 'Cơ quan ban hành', 'text', 'full'], ['NgayHieuLuc', 'Hiệu lực từ', 'date'], ['NgayHetHan', 'Hết hạn', 'date'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Chưa có', 2: 'Đang làm', 3: 'Đã có/Hợp lệ', 4: 'Hết hạn' }],
      ['GhiChu', 'Ghi chú', 'ta', 'full']],
    nhatky: [['Ngay', 'Ngày', 'date'], ['ThoiTiet', 'Thời tiết', 'text'], ['SoNhanLuc', 'Số nhân lực', 'num'],
      ['ThietBi', 'Thiết bị', 'text', 'full'], ['NoiDungThucHien', 'Nội dung thực hiện', 'ta', 'full'],
      ['KhoiLuongThucHien', 'Khối lượng', 'num'], ['VanDe', 'Vướng mắc trong ngày', 'ta', 'full'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Nháp', 2: 'Đã ghi', 3: 'Đã duyệt' }],
      ['GhiChu', 'Ghi chú', 'ta', 'full']],
    ruiro: [['Loai', 'Loại', 'sel', null, false, LOAI_RR], ['MoTa', 'Mô tả', 'text', 'full', true],
      ['KhaNang', 'Khả năng', 'sel', null, false, MUC], ['MucDoAnhHuong', 'Ảnh hưởng', 'sel', null, false, MUC],
      ['BienPhap', 'Biện pháp', 'ta', 'full'], ['NgayPhatHien', 'Ngày phát hiện', 'date'], ['HanXuLy', 'Hạn xử lý', 'date'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Mới', 2: 'Đang xử lý', 3: 'Đã đóng' }],
      ['GhiChu', 'Ghi chú', 'ta', 'full']]
  };
  var NUM = { PhanTramHoanThanh: 1, TrongSo: 1, LoaiPhuThuoc: 1, DoTreNgay: 1, LoaiHoSo: 1, TrangThai: 1, SoNhanLuc: 1, KhoiLuongThucHien: 1, Loai: 1, KhaNang: 1, MucDoAnhHuong: 1 };
  var SAVE_ACT = { tiendo: 'TienDo_Save', phuthuoc: 'TienDo_PhuThuoc_Save', hoso: 'HoSo_Save', nhatky: 'NhatKy_Save', ruiro: 'RuiRo_Save' };
  var DEL_ACT = { tiendo: 'TienDo_Delete', phuthuoc: 'TienDo_PhuThuoc_Delete', hoso: 'HoSo_Delete', nhatky: 'NhatKy_Delete', ruiro: 'RuiRo_Delete' };
  var LIST_ACT = { tiendo: 'TienDo_GetList', phuthuoc: 'TienDo_PhuThuoc_GetList', hoso: 'HoSo_GetList', nhatky: 'NhatKy_GetList', ruiro: 'RuiRo_GetList' };

  function num(n) { return (n === null || n === undefined) ? '—' : Number(n).toLocaleString('vi-VN'); }
  function dmy(s) { return s ? String(s).substring(0, 10).split('-').reverse().join('/') : '—'; }
  function el(t, c) { var e = document.createElement(t); if (c) e.className = c; return e; }

  function App(host, duAnId) {
    var TD = null, tdList = [];
    host.classList.add('sbdt');
    host.innerHTML =
      '<div class="sum" data-strip></div>' +
      '<div class="sec" data-s="td"><div class="sec-h"><span class="step">1</span><b>Tiến độ / Gantt</b><span class="n" data-n="td"></span>' +
      '<button class="btn primary sm" data-add="tiendo">+ Công tác</button></div><div class="sec-b"><div class="cards" data-l="tiendo"></div><div class="empty" data-e="tiendo" hidden>Chưa có công tác. Bấm “+ Công tác”.</div>' +
      '<div data-sub="phuthuoc" hidden><div style="display:flex;align-items:center;gap:9px;margin:14px 0 6px"><b style="font-size:.9rem">Phụ thuộc (công tác trước)</b><span class="n" data-n="phuthuoc" style="margin-left:4px"></span><button class="btn sm" data-add="phuthuoc" style="margin-left:auto">+ Phụ thuộc</button></div><div class="cards" data-l="phuthuoc"></div><div class="empty" data-e="phuthuoc" hidden>Chưa khai báo phụ thuộc.</div></div></div></div>' +
      '<div class="sec" data-s="hs"><div class="sec-h"><span class="step">2</span><b>Hồ sơ pháp lý &amp; đầu tư</b><span class="n" data-n="hs"></span>' +
      '<button class="btn primary sm" data-add="hoso">+ Hồ sơ</button></div><div class="sec-b"><div class="cards" data-l="hoso"></div><div class="empty" data-e="hoso" hidden>Chưa có hồ sơ.</div></div></div>' +
      '<div class="sec" data-s="nk"><div class="sec-h"><span class="step">3</span><b>Nhật ký thi công</b><span class="n" data-n="nk"></span>' +
      '<button class="btn primary sm" data-add="nhatky">+ Nhật ký</button></div><div class="sec-b"><div class="cards" data-l="nhatky"></div><div class="empty" data-e="nhatky" hidden>Chưa có nhật ký.</div></div></div>' +
      '<div class="sec" data-s="rr"><div class="sec-h"><span class="step">4</span><b>Rủi ro &amp; vấn đề</b><span class="n" data-n="rr"></span>' +
      '<button class="btn primary sm" data-add="ruiro">+ Rủi ro</button></div><div class="sec-b"><div class="cards" data-l="ruiro"></div><div class="empty" data-e="ruiro" hidden>Chưa ghi nhận rủi ro.</div></div></div>';
    var ov = el('div', 'sbdt-ov'); ov.innerHTML = '<form class="sheet" onsubmit="return false"><div class="sheet-h"><b data-title></b><button class="ic" type="button" data-x>✕</button></div><div class="sheet-b" data-body></div><div class="sheet-f"><button class="btn" type="button" data-cancel>Hủy</button><button class="btn primary" type="button" data-save>Lưu</button></div></form>';
    document.body.appendChild(ov);
    var toast = el('div', 'sbdt-toast'); document.body.appendChild(toast);
    function msg(m) { toast.textContent = m; toast.classList.add('on'); setTimeout(function () { toast.classList.remove('on'); }, 1900); }
    var $ = function (s) { return host.querySelector(s); };

    function pill(map, v) { var s = map[v] || ['', '']; return '<span class="pill ' + s[1] + '">' + (s[0] || '—') + '</span>'; }
    function acts() { return '<div class="rowacts"><button class="ic ed">' + EDIT + '</button><button class="ic rm">' + DELI + '</button></div>'; }

    // ---- dải tổng hợp ----
    var S = { ct: 0, tien: null, tre: 0, rrmo: 0, hsok: 0, hstong: 0 };
    function paintStrip() {
      var strip = $('[data-strip]'); if (!strip) return;
      function t(lb, v, tone) { return '<div class="t"><small>' + lb + '</small><b' + (tone ? ' style="color:' + tone + '"' : '') + '>' + v + '</b></div>'; }
      strip.innerHTML =
        t('Số công tác', S.ct) +
        t('Tiến độ TB', S.tien == null ? '—' : S.tien + '%', S.tien != null && S.tien >= 100 ? 'var(--ok)' : null) +
        t('Công tác trễ', S.tre, S.tre > 0 ? 'var(--danger)' : null) +
        t('Rủi ro đang mở', S.rrmo, S.rrmo > 0 ? 'var(--warn)' : null) +
        t('Hồ sơ hợp lệ', S.hstong ? (S.hsok + '/' + S.hstong) : '—', (S.hstong && S.hsok < S.hstong) ? 'var(--warn)' : null);
    }

    // ---- 1) TIẾN ĐỘ + PHỤ THUỘC ----
    function loadTienDo() {
      post(LIST_ACT.tiendo, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; tdList = rows; $('[data-n="td"]').textContent = rows.length + ' công tác'; $('[data-e="tiendo"]').hidden = rows.length > 0;
        // dải: tiến độ TB có trọng số, số trễ
        var sw = 0, swp = 0, tre = 0;
        rows.forEach(function (r) { var w = Number(r.TrongSo) || 0, p = Number(r.PhanTramHoanThanh) || 0; sw += w; swp += w * p; if (r.TrangThai === 4) tre++; });
        S.ct = rows.length; S.tre = tre;
        S.tien = rows.length ? Math.round(sw > 0 ? swp / sw : rows.reduce(function (a, r) { return a + (Number(r.PhanTramHoanThanh) || 0); }, 0) / rows.length) : null;
        paintStrip();
        var L = $('[data-l="tiendo"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card' + (TD && TD.Id === r.Id ? ' sel' : ''));
          var bar = '<div style="height:6px;border-radius:4px;background:var(--ksoft);overflow:hidden;margin-top:4px"><div style="height:100%;width:' + Math.max(0, Math.min(100, Number(r.PhanTramHoanThanh) || 0)) + '%;background:var(--k)"></div></div>';
          c.innerHTML = pill(ST_TD, r.TrangThai) + '<div class="t">' + (r.IsMoc ? '◆ ' : '') + (r.STT ? r.STT + '. ' : '') + (r.TenCongViec || '') + '</div>' +
            '<div class="kv"><span>' + (r.MaWBS || '') + '</span><span>KH: <b>' + dmy(r.KeHoach_TuNgay) + '→' + dmy(r.KeHoach_DenNgay) + '</b></span><span>%HT: <b>' + num(r.PhanTramHoanThanh) + '</b></span></div>' + bar + acts();
          c.onclick = function (e) { if (e.target.closest('.ic')) return; TD = r; loadTienDo(); openPhuThuoc(); };
          c.querySelector('.ed').onclick = function () { edit('tiendo', r); };
          c.querySelector('.rm').onclick = function () { del('tiendo', r, loadTienDo); };
          L.appendChild(c);
        });
        if (TD && !rows.some(function (r) { return r.Id === TD.Id; })) { TD = null; $('[data-sub="phuthuoc"]').hidden = true; }
      }).catch(function (e) { msg(e.message); });
    }
    function openPhuThuoc() { $('[data-sub="phuthuoc"]').hidden = false; $('[data-add="phuthuoc"]').disabled = false; loadPhuThuoc(); }
    function loadPhuThuoc() {
      post(LIST_ACT.phuthuoc, { ParentId: TD.Id }).then(function (rows) {
        rows = rows || []; $('[data-n="phuthuoc"]').textContent = rows.length; $('[data-e="phuthuoc"]').hidden = rows.length > 0;
        var L = $('[data-l="phuthuoc"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var truoc = tdList.filter(function (x) { return x.Id === r.TienDoTruocId; })[0];
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = '<span class="pill">' + (LPT_S[r.LoaiPhuThuoc] || 'FS') + '</span><div class="t">' + (truoc ? (truoc.TenCongViec || '') : '(công tác trước)') + '</div>' +
            '<div class="kv"><span>Độ trễ: <b>' + (r.DoTreNgay != null ? r.DoTreNgay + ' ngày' : '—') + '</b></span></div>' + acts();
          c.querySelector('.ed').onclick = function () { edit('phuthuoc', r); };
          c.querySelector('.rm').onclick = function () { del('phuthuoc', r, loadPhuThuoc); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // ---- 2) HỒ SƠ PHÁP LÝ ----
    function loadHoSo() {
      post(LIST_ACT.hoso, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; $('[data-n="hs"]').textContent = rows.length + ' hồ sơ'; $('[data-e="hoso"]').hidden = rows.length > 0;
        S.hstong = rows.length; S.hsok = rows.filter(function (r) { return r.TrangThai === 3; }).length; paintStrip();
        var L = $('[data-l="hoso"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = pill(ST_HS, r.TrangThai) + '<div class="t">' + (r.TenHoSo || '') + '</div>' +
            '<div class="kv"><span>' + (LOAI_HS[r.LoaiHoSo] || '') + '</span><span>' + (r.SoVanBan || '') + '</span><span>BH: <b>' + dmy(r.NgayBanHanh) + '</b></span>' + (r.NgayHetHan ? '<span>Hết hạn: <b>' + dmy(r.NgayHetHan) + '</b></span>' : '') + '</div>' + acts();
          c.querySelector('.ed').onclick = function () { edit('hoso', r); };
          c.querySelector('.rm').onclick = function () { del('hoso', r, loadHoSo); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // ---- 3) NHẬT KÝ ----
    function loadNhatKy() {
      post(LIST_ACT.nhatky, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; $('[data-n="nk"]').textContent = rows.length + ' ngày'; $('[data-e="nhatky"]').hidden = rows.length > 0;
        var L = $('[data-l="nhatky"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = pill(ST_NK, r.TrangThai) + '<div class="t">' + dmy(r.Ngay) + (r.ThoiTiet ? ' · ' + r.ThoiTiet : '') + '</div>' +
            '<div class="kv"><span>NL: <b>' + num(r.SoNhanLuc) + '</b></span><span>KL: <b>' + num(r.KhoiLuongThucHien) + '</b></span></div>' + (r.NoiDungThucHien ? '<div class="kv">' + r.NoiDungThucHien + '</div>' : '') + acts();
          c.querySelector('.ed').onclick = function () { edit('nhatky', r); };
          c.querySelector('.rm').onclick = function () { del('nhatky', r, loadNhatKy); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // ---- 4) RỦI RO ----
    function loadRuiRo() {
      post(LIST_ACT.ruiro, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; $('[data-n="rr"]').textContent = rows.length + ' mục'; $('[data-e="ruiro"]').hidden = rows.length > 0;
        S.rrmo = rows.filter(function (r) { return r.TrangThai !== 3; }).length; paintStrip();
        var L = $('[data-l="ruiro"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var ut = Number(r.MucDoUuTien) || 0, tone = ut >= 6 ? 'd' : ut >= 3 ? 'w' : '';
          var c = el('div', 'card'); c.style.cursor = 'default';
          c.innerHTML = pill(ST_RR, r.TrangThai) + '<div class="t">' + (LOAI_RR[r.Loai] || '') + ': ' + (r.MoTa || '') + '</div>' +
            '<div class="kv"><span>Khả năng: <b>' + (MUC[r.KhaNang] || '—') + '</b></span><span>Ảnh hưởng: <b>' + (MUC[r.MucDoAnhHuong] || '—') + '</b></span><span class="pill ' + tone + '">Ưu tiên ' + (ut || '—') + '</span>' + (r.HanXuLy ? '<span>Hạn: <b>' + dmy(r.HanXuLy) + '</b></span>' : '') + '</div>' + acts();
          c.querySelector('.ed').onclick = function () { edit('ruiro', r); };
          c.querySelector('.rm').onclick = function () { del('ruiro', r, loadRuiRo); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // ---- form dùng chung ----
    function fieldHtml(f) {
      var k = f[0], lab = f[1], ty = f[2], cls = f[3], req = f[4], opt = f[5], id = 'ftd_' + k, w = cls === 'full' ? ' full' : '';
      if (ty === 'sel') {
        var o = opt === 'tiendo'
          ? tdList.filter(function (x) { return !TD || x.Id !== TD.Id; }).map(function (x) { return [x.Id, (x.STT ? x.STT + '. ' : '') + (x.TenCongViec || '')]; })
          : Object.keys(opt).map(function (v) { return [v, opt[v]]; });
        return '<div class="' + w + '"><label>' + lab + (req ? ' *' : '') + '</label><select id="' + id + '"><option value="">—</option>' + o.map(function (p) { return '<option value="' + p[0] + '">' + p[1] + '</option>'; }).join('') + '</select></div>';
      }
      if (ty === 'ta') return '<div class="' + w + '"><label>' + lab + '</label><textarea id="' + id + '"></textarea></div>';
      if (ty === 'chk') return '<div class="' + w + '" style="display:flex;align-items:center;gap:8px;padding-top:18px"><input type="checkbox" id="' + id + '" style="width:auto;min-height:auto"><label style="margin:0">' + lab + '</label></div>';
      var t = ty === 'num' ? 'number' : ty === 'date' ? 'date' : 'text';
      return '<div class="' + w + '"><label>' + lab + (req ? ' *' : '') + '</label><input type="' + t + '" id="' + id + '"></div>';
    }
    var curEnt = null, curRow = null, curReload = null;
    var RELOAD = { tiendo: function () { loadTienDo(); }, phuthuoc: function () { loadPhuThuoc(); }, hoso: function () { loadHoSo(); }, nhatky: function () { loadNhatKy(); }, ruiro: function () { loadRuiRo(); } };
    var NAMES = { tiendo: 'công tác', phuthuoc: 'phụ thuộc', hoso: 'hồ sơ', nhatky: 'nhật ký', ruiro: 'rủi ro' };
    var RT = { tiendo: 'TIENDO', phuthuoc: 'PHUTHUOC', hoso: 'HOSOPHAPLY', nhatky: 'NHATKY', ruiro: 'RUIRO' };
    function closeSheet() { ov.classList.remove('open'); ov.querySelector('[data-save]').textContent = 'Lưu'; }
    function edit(ent, row) {
      curEnt = ent; curRow = row; curReload = RELOAD[ent];
      ov.querySelector('[data-title]').textContent = (row ? 'Sửa ' : 'Thêm ') + NAMES[ent];
      ov.querySelector('[data-body]').innerHTML = F[ent].map(fieldHtml).join('');
      F[ent].forEach(function (f) {
        var k = f[0], ty = f[2], e = document.getElementById('ftd_' + k); if (!e) return; var v = row ? row[k] : null;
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
      if (curEnt === 'phuthuoc') b.TienDoId = TD.Id;
      F[curEnt].forEach(function (f) {
        var k = f[0], ty = f[2], e = document.getElementById('ftd_' + k); if (!e) return;
        var v = ty === 'chk' ? (e.checked ? 'true' : 'false') : (e.value === '' ? null : e.value);
        if (v !== null && NUM[k]) v = Number(v); b[k] = v;
      });
      if (curEnt === 'tiendo' && !b.TenCongViec) { msg('Nhập tên công việc'); return; }
      if (curEnt === 'phuthuoc' && !b.TienDoTruocId) { msg('Chọn công tác trước'); return; }
      if (curEnt === 'ruiro' && !b.MoTa) { msg('Nhập mô tả rủi ro'); return; }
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
    paintStrip(); loadTienDo(); loadHoSo(); loadNhatKy(); loadRuiRo();
  }

  window.SBDuAnTienDoApp = {
    mount: function (host, duAnId) {
      if (typeof host === 'string') host = document.querySelector(host);
      if (!host) return;
      if (!duAnId) { var idEl = document.getElementById('Id'); duAnId = idEl ? idEl.value : ''; }
      if (!duAnId) { host.innerHTML = '<div class="sbdt"><div class="empty">Chưa xác định dự án (thiếu DuAnId).</div></div>'; return; }
      App(host, duAnId);
    }
  };
})();

/* QLDA 360 Phase 2 - Đấu thầu & Hợp đồng (gọi action C# thật /QuanLyDuAn/DauThau_*).
   Dùng: SBDauThauApp.mount(hostEl, duAnId). Nếu không truyền duAnId sẽ đọc $('#Id').val().
   Lưu ý: cần build backend C# (Visual Studio) để các action hoạt động; demo mock chưa có. */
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

  var ST_GT = { 1: ['Chuẩn bị', ''], 2: ['Mời thầu', 'w'], 3: ['Chấm thầu', 'w'], 4: ['Đã giao', 'g'], 5: ['Hủy', 'd'] };
  var ST_HD = { 1: ['Dự thảo', ''], 2: ['Đã ký', 'g'], 3: ['Đang thực hiện', 'w'], 4: ['Hoàn thành', 'g'], 5: ['Thanh lý', 'd'] };
  var LMS = { 1: 'Vật tư', 2: 'Thi công' }, HTLC = { 1: 'Rộng rãi', 2: 'Hạn chế', 3: 'Chỉ định', 4: 'Chào giá' };
  var EDIT = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg>';
  var DELI = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M4 7h16M9 7V5h6v2M6 7l1 13h10l1-13"/></svg>';

  var F = {
    goithau: [['TenGoiThau', 'Tên gói thầu', 'text', 'full', true], ['MaGoiThau', 'Mã', 'text'],
      ['LoaiMuaSam', 'Loại mua sắm', 'sel', null, false, { 1: 'Vật tư', 2: 'Thi công/giao thầu' }],
      ['HinhThucLuaChon', 'Hình thức', 'sel', null, false, HTLC], ['GiaGoiThau', 'Giá gói (₫)', 'num'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Chuẩn bị', 2: 'Mời thầu', 3: 'Chấm thầu', 4: 'Đã giao', 5: 'Hủy' }],
      ['NgayMoiThau', 'Ngày mời thầu', 'date'], ['NgayDongThau', 'Ngày đóng thầu', 'date'],
      ['NgayChonThau', 'Ngày chọn thầu', 'date'], ['NgayKyHD', 'Ngày ký HĐ', 'date'],
      ['SoNhaThauNop', 'Số NT nộp', 'num'], ['GhiChu', 'Ghi chú', 'ta', 'full']],
    hopdong: [['SoHopDong', 'Số hợp đồng', 'text'], ['TenHopDong', 'Tên hợp đồng', 'text', 'full'],
      ['NhaThau', 'Nhà thầu', 'text', 'full'], ['LoaiHopDongId', 'Loại HĐ', 'sel', null, false, 'loaihd'],
      ['GiaTriHopDong', 'Giá trị HĐ (₫)', 'num'],
      ['LoaiTinhPhi', 'Loại tính phí', 'sel', null, false, { 1: 'Theo giờ (Time & Material)', 2: 'Cố định theo mốc nghiệm thu', 3: 'Trọn gói / thu trước', 4: 'Thuê bao định kỳ' }],
      ['DonGiaGio', 'Đơn giá giờ (₫/giờ, T&M)', 'num'],
      ['ChuKyThueBaoThang', 'Chu kỳ thuê bao (tháng)', 'num'], ['GiaTriMoiKy', 'Giá trị mỗi kỳ (₫, thuê bao)', 'num'], ['SoGioGoi', 'Gói giờ hỗ trợ (giờ)', 'num'],
      ['TrangThai', 'Trạng thái', 'sel', null, false, { 1: 'Dự thảo', 2: 'Đã ký', 3: 'Đang thực hiện', 4: 'Hoàn thành', 5: 'Thanh lý' }],
      ['NgayKy', 'Ngày ký', 'date'], ['HieuLuc_TuNgay', 'Hiệu lực từ', 'date'], ['HieuLuc_DenNgay', 'Hiệu lực đến', 'date'],
      ['BaoHanh_TuNgay', 'Bảo hành từ', 'date'], ['BaoHanh_DenNgay', 'Bảo hành đến', 'date'], ['GhiChu', 'Ghi chú', 'ta', 'full']],
    phuluc: [['SoPhuLuc', 'Số phụ lục', 'text'], ['NgayKy', 'Ngày ký', 'date'],
      ['GiaTriThayDoi', 'Giá trị thay đổi (₫)', 'num'], ['SoNgayThayDoi', 'Số ngày thay đổi', 'num'], ['NoiDung', 'Nội dung', 'ta', 'full']],
    dotthanhtoan: [['SoDot', 'Số đợt', 'num'], ['TenDot', 'Tên đợt', 'text'], ['MocDieuKien', 'Mốc/điều kiện', 'text', 'full'],
      ['TyLePhanTram', 'Tỷ lệ %', 'num'], ['SoTien', 'Số tiền (₫)', 'num'], ['NgayDuKien', 'Ngày dự kiến', 'date'],
      ['NgayThucTe', 'Ngày thực tế', 'date'], ['NgayNghiemThu', 'Ngày nghiệm thu', 'date'], ['DaThanhToan', 'Đã thanh toán', 'chk'], ['GhiChu', 'Ghi chú', 'ta', 'full']]
  };
  var NUM = { LoaiMuaSam: 1, HinhThucLuaChon: 1, TrangThai: 1, SoNhaThauNop: 1, GiaGoiThau: 1, GiaTriHopDong: 1, GiaTriThayDoi: 1, SoNgayThayDoi: 1, SoDot: 1, TyLePhanTram: 1, SoTien: 1, LoaiTinhPhi: 1, DonGiaGio: 1, ChuKyThueBaoThang: 1, GiaTriMoiKy: 1, SoGioGoi: 1 };
  var SAVE_ACT = { goithau: 'DauThau_GoiThau_Save', hopdong: 'DauThau_HopDong_Save', phuluc: 'DauThau_PhuLuc_Save', dotthanhtoan: 'DauThau_DotThanhToan_Save' };
  var DEL_ACT = { goithau: 'DauThau_GoiThau_Delete', hopdong: 'DauThau_HopDong_Delete', phuluc: 'DauThau_PhuLuc_Delete', dotthanhtoan: 'DauThau_DotThanhToan_Delete' };
  var LIST_ACT = { goithau: 'DauThau_GoiThau_GetList', hopdong: 'DauThau_HopDong_GetList', phuluc: 'DauThau_PhuLuc_GetList', dotthanhtoan: 'DauThau_DotThanhToan_GetList' };

  function vnd(n) { return (n === null || n === undefined) ? '—' : Number(n).toLocaleString('vi-VN') + ' ₫'; }
  function dmy(s) { return s ? String(s).substring(0, 10).split('-').reverse().join('/') : '—'; }
  function el(t, c) { var e = document.createElement(t); if (c) e.className = c; return e; }

  function SBDauThau(host, duAnId) {
    var loaihd = [], GT = null, HD = null;
    host.classList.add('sbdt');
    host.innerHTML =
      '<div class="sec" data-s="bg"><div class="sec-h"><span class="step">₫</span><b>Báo giá của dự án</b><span class="n" data-n="bg"></span>' +
      '<button class="btn primary sm" data-bg-tao title="Báo giá mới điền sẵn: khách = chủ đầu tư, tiêu đề = tên dự án, đợt theo hợp đồng">+ Tạo báo giá</button></div>' +
      '<div class="sec-b"><div class="cards" data-l="baogia"></div><div class="empty" data-e="baogia" hidden>Dự án chưa có báo giá. Bấm “Tạo báo giá” — hệ thống tự điền khách hàng, tiêu đề, đợt thanh toán.</div></div></div>' +
      '<div class="sec" data-s="gt"><div class="sec-h"><span class="step">1</span><b>Gói thầu</b><span class="n" data-n="gt"></span>' +
      '<button class="btn primary sm" data-add="goithau">+ Thêm</button></div><div class="sec-b"><div class="cards" data-l="goithau"></div><div class="empty" data-e="goithau" hidden>Chưa có gói thầu. Bấm “Thêm”.</div></div></div>' +
      '<div class="sec off" data-s="hd"><div class="sec-h"><span class="step">2</span><b>Hợp đồng</b><span class="n" data-n="hd"></span>' +
      '<button class="btn primary sm" data-add="hopdong" disabled>+ Thêm</button></div><div class="sec-b"><div class="empty" data-hint="hd">Chọn một gói thầu ở trên.</div><div class="cards" data-l="hopdong"></div><div class="empty" data-e="hopdong" hidden>Gói thầu này chưa có hợp đồng.</div></div></div>' +
      '<div class="sec off" data-s="con"><div class="sec-h"><span class="step">3</span><b>Phụ lục & Đợt thanh toán</b></div><div class="sec-b"><div class="empty" data-hint="con">Chọn một hợp đồng ở trên.</div>' +
      '<div data-con hidden><div style="display:flex;align-items:center;gap:9px;margin-bottom:6px"><b style="font-size:.9rem">Phụ lục hợp đồng</b><button class="btn sm" data-add="phuluc" style="margin-left:auto">+ Phụ lục</button></div><div class="cards" data-l="phuluc"></div><div class="empty" data-e="phuluc" hidden>Chưa có phụ lục.</div>' +
      '<div data-tt style="margin-top:14px;border:1px solid var(--line,#e5e9f0);border-radius:12px;padding:10px 12px"><div style="display:flex;align-items:center;gap:9px;flex-wrap:wrap"><b style="font-size:.9rem">Thu trước / tạm ứng</b><span data-tt-sum style="font-size:.84rem;color:var(--mut)"></span>' +
      '<button class="btn sm" data-tt-gan style="margin-left:auto" title="Gắn phiếu thu (của dự án) làm tiền khách trả trước cho hợp đồng này">+ Gắn phiếu thu</button><button class="btn sm" data-tt-auto title="Trừ số dư thu trước vào các đợt đã nghiệm thu / đã xuất HĐ, theo thứ tự đợt">↧ Cấn trừ tự động</button></div>' +
      '<div data-tt-l style="margin-top:6px"></div><div style="font-size:.76rem;color:var(--mut);margin-top:4px">Không sinh bút toán mới: phiếu thu đã ghi Nợ 111/112 / Có 131, hóa đơn ghi Nợ 131 / Có 511 — tiền thu trước tự bù trừ trên TK 131. Đợt được cấn trừ đủ sẽ chuyển “Đã thanh toán”.</div></div>' +
      '<div style="display:flex;align-items:center;gap:9px;margin:14px 0 6px"><b style="font-size:.9rem">Đợt thanh toán</b><button class="btn sm" data-tm hidden title="Gom giờ công ĐÃ DUYỆT trong kỳ × đơn giá giờ thành một đợt" style="margin-left:auto">⏱ Lập đợt T&amp;M</button><button class="btn sm" data-add="dotthanhtoan">+ Đợt</button></div><div class="cards" data-l="dotthanhtoan"></div><div class="empty" data-e="dotthanhtoan" hidden>Chưa có đợt thanh toán.</div>' +
      '<div class="sbdt-drop" style="margin-top:14px">📎 Hồ sơ đính kèm dùng khối đính kèm dùng chung (RefType "HopDongDA").</div></div></div>';
    var ov = el('div', 'sbdt-ov'); ov.innerHTML = '<form class="sheet" onsubmit="return false"><div class="sheet-h"><b data-title></b><button class="ic" type="button" data-x>✕</button></div><div class="sheet-b" data-body></div><div class="sheet-f"><button class="btn" type="button" data-cancel>Hủy</button><button class="btn primary" type="button" data-save>Lưu</button></div></form>';
    document.body.appendChild(ov);
    var toast = el('div', 'sbdt-toast'); document.body.appendChild(toast);
    function msg(m) { toast.textContent = m; toast.classList.add('on'); setTimeout(function () { toast.classList.remove('on'); }, 1900); }
    var $ = function (s) { return host.querySelector(s); };

    function pill(map, v) { var s = map[v] || ['', '']; return '<span class="pill ' + s[1] + '">' + (s[0] || '—') + '</span>'; }
    function acts() { return '<div class="rowacts"><button class="ic ed">' + EDIT + '</button><button class="ic rm">' + DELI + '</button></div>'; }

    function loadGT() {
      post(LIST_ACT.goithau, { ParentId: duAnId }).then(function (rows) {
        rows = rows || []; $('[data-n="gt"]').textContent = rows.length + ' gói'; $('[data-e="goithau"]').hidden = rows.length > 0;
        var L = $('[data-l="goithau"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card' + (GT && GT.Id === r.Id ? ' sel' : ''));
          c.innerHTML = pill(ST_GT, r.TrangThai) + '<div class="t">' + (r.TenGoiThau || '') + '</div>' +
            '<div class="kv"><span>' + (r.MaGoiThau || '') + '</span><span>Loại: <b>' + (LMS[r.LoaiMuaSam] || '—') + '</b></span><span>Giá: <b>' + vnd(r.GiaGoiThau) + '</b></span><span>NT nộp: <b>' + (r.SoNhaThauNop != null ? r.SoNhaThauNop : '—') + '</b></span></div>' + acts();
          c.onclick = function (e) { if (e.target.closest('.ic')) return; GT = r; HD = null; loadGT(); openHD(); };
          c.querySelector('.ed').onclick = function () { edit('goithau', r); };
          c.querySelector('.rm').onclick = function () { del('goithau', r, loadGT); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }
    function openHD() { var s = $('[data-s="hd"]'); s.classList.remove('off'); $('[data-add="hopdong"]').disabled = false; $('[data-hint="hd"]').hidden = true; resetCon(); loadHD(); }
    function resetCon() { $('[data-s="con"]').classList.add('off'); $('[data-hint="con"]').hidden = false; $('[data-con]').hidden = true; }
    function loadHD() {
      post(LIST_ACT.hopdong, { ParentId: GT.Id }).then(function (rows) {
        rows = rows || []; $('[data-n="hd"]').textContent = rows.length + ' HĐ'; $('[data-e="hopdong"]').hidden = rows.length > 0;
        var L = $('[data-l="hopdong"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card' + (HD && HD.Id === r.Id ? ' sel' : ''));
          c.innerHTML = pill(ST_HD, r.TrangThai) + '<div class="t">' + (r.SoHopDong || '(chưa số)') + ' — ' + (r.TenHopDong || '') + '</div>' +
            '<div class="kv"><span>NT: <b>' + (r.NhaThau || '—') + '</b></span><span>Giá trị: <b>' + vnd(r.GiaTriHopDong) + '</b></span>' + (r.LoaiTinhPhi ? '<span>Tính phí: <b>' + ({ 1: 'Theo giờ' + (r.DonGiaGio ? ' · ' + vnd(r.DonGiaGio) + '/h' : ''), 2: 'Theo mốc', 3: 'Trọn gói', 4: 'Thuê bao' + (r.GiaTriMoiKy ? ' · ' + vnd(r.GiaTriMoiKy) + '/' + (r.ChuKyThueBaoThang || 1) + ' th' : '') })[r.LoaiTinhPhi] + '</b></span>' : '') + '<span>Ký: <b>' + dmy(r.NgayKy) + '</b></span>' + (BG_HD[String(r.Id).toLowerCase()] ? '<span class="pill g" data-tubg title="Mở báo giá gốc">Từ báo giá ' + (BG_HD[String(r.Id).toLowerCase()].SoBaoGia || '') + '</span>' : '') + '</div>' + acts();
          c.onclick = function (e) { if (e.target.closest('.ic')) return; var tb = e.target.closest('[data-tubg]'); if (tb) { moCrm('baogia=' + BG_HD[String(r.Id).toLowerCase()].Id); return; } HD = r; loadHD(); openCon(); };
          c.querySelector('.ed').onclick = function () { edit('hopdong', r); };
          c.querySelector('.rm').onclick = function () { del('hopdong', r, loadHD); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }
    function openCon() { $('[data-s="con"]').classList.remove('off'); $('[data-hint="con"]').hidden = true; $('[data-con]').hidden = false; $('[data-tm]').style.display = (HD && Number(HD.LoaiTinhPhi) === 1) ? '' : 'none'; loadSub('phuluc'); taiDot(); }
    function loadSub(ent) {
      post(LIST_ACT[ent], { ParentId: HD.Id }).then(function (rows) {
        rows = rows || []; $('[data-e="' + ent + '"]').hidden = rows.length > 0;
        var L = $('[data-l="' + ent + '"]'); L.innerHTML = '';
        rows.forEach(function (r) {
          var c = el('div', 'card'); c.style.cursor = 'default';
          if (ent === 'phuluc') {
            c.innerHTML = '<div class="t">' + (r.SoPhuLuc || 'Phụ lục') + '</div><div class="kv"><span>Ký: <b>' + dmy(r.NgayKy) + '</b></span><span>Thay đổi: <b>' + vnd(r.GiaTriThayDoi) + '</b></span>' + (r.SoNgayThayDoi ? '<span>± ' + r.SoNgayThayDoi + ' ngày</span>' : '') + '</div>' + (r.NoiDung ? '<div class="kv">' + r.NoiDung + '</div>' : '') + acts();
          } else {
            c.innerHTML = '<span class="pill ' + (r.DaThanhToan ? 'g' : 'w') + '">' + (r.DaThanhToan ? 'Đã thanh toán' : 'Chưa') + '</span><div class="t">Đợt ' + (r.SoDot != null ? r.SoDot : '') + (r.TenDot ? ' — ' + r.TenDot : '') + '</div>' +
              '<div class="kv"><span>Tỷ lệ: <b>' + (r.TyLePhanTram != null ? r.TyLePhanTram : '—') + '%</b></span><span>Số tiền: <b>' + vnd(r.SoTien) + '</b></span><span>Dự kiến: <b>' + dmy(r.NgayDuKien) + '</b></span></div>' + (r.MocDieuKien ? '<div class="kv">Mốc: ' + r.MocDieuKien + '</div>' : '') + acts();
          }
          if (ent === 'dotthanhtoan') {
            var hdTag = el('div', 'kv');
            hdTag.innerHTML = (r.NgayNghiemThu ? '<span>Nghiệm thu: <b>' + dmy(r.NgayNghiemThu) + '</b></span>' : '') + (r.NgayNghiemThu && !r.SoHoaDon && !r.NgayXuatHoaDon ? '<span class="pill w" title="Đã nghiệm thu nhưng chưa xuất hóa đơn">Cần xuất HĐ</span>' : '') +
              (r.SoHoaDon ? '<span>Hóa đơn: <b>' + r.SoHoaDon + '</b> · ' + dmy(r.NgayXuatHoaDon) + '</span>'
              : (r.NgayXuatHoaDon ? '<span style="color:var(--primary-color, #1d4ed8)">Đã lập HĐ nháp · ' + dmy(r.NgayXuatHoaDon) + '</span>' : ''));
            var bx = el('button', 'btn sm'); bx.type = 'button'; bx.textContent = r.SoHoaDon ? '🧾 Xem HĐ' : '🧾 Xuất HĐ'; bx.title = 'Lập hóa đơn bán ra từ đợt này (phân hệ Hóa đơn điện tử)';
            bx.style.marginTop = '6px'; bx.onclick = function (e) { e.stopPropagation(); xuatHD(r); };
            hdTag.appendChild(bx);
            var tt = TT && TT.dot[String(r.Id).toLowerCase()];
            if (tt && tt.DaCanTru > 0) { var sp = el('span'); sp.innerHTML = 'Cấn trừ thu trước: <b>' + vnd(tt.DaCanTru) + '</b>' + (tt.ConLai > 0 ? ' · còn <b>' + vnd(tt.ConLai) + '</b>' : ''); hdTag.insertBefore(sp, bx); }
            if (TT && TT.soDu > 0 && (!tt || tt.ConLai > 0) && !r.DaThanhToan) {
              var bc = el('button', 'btn sm'); bc.type = 'button'; bc.textContent = '↧ Cấn trừ'; bc.title = 'Trừ tiền thu trước (số dư ' + vnd(TT.soDu) + ') vào đợt này';
              bc.style.marginTop = '6px'; bc.onclick = function (e) { e.stopPropagation(); canTru(r, tt); }; hdTag.appendChild(bc);
            }
            if (!r.DaThanhToan && window.SBVietQR) {
              var bq = el('button', 'btn sm'); bq.type = 'button'; bq.textContent = '▦ QR'; bq.title = 'Mã VietQR để khách chuyển khoản số còn phải thu của đợt';
              bq.style.marginTop = '6px'; bq.onclick = function (e) { e.stopPropagation(); qrDot(r, tt); }; hdTag.appendChild(bq);
            }
            c.appendChild(hdTag);
          }
          c.querySelector('.ed').onclick = function () { edit(ent, r); };
          c.querySelector('.rm').onclick = function () { del(ent, r, function () { loadSub(ent); }); };
          L.appendChild(c);
        });
      }).catch(function (e) { msg(e.message); });
    }

    // form
    function fieldHtml(f) {
      var k = f[0], lab = f[1], ty = f[2], cls = f[3], req = f[4], opt = f[5], id = 'fdt_' + k, w = cls === 'full' ? ' full' : '';
      if (ty === 'sel') { var o = opt === 'loaihd' ? loaihd.map(function (x) { return [x.Id, x.TenGoi]; }) : Object.keys(opt).map(function (v) { return [v, opt[v]]; });
        return '<div class="' + w + '"><label>' + lab + '</label><select id="' + id + '"><option value="">—</option>' + o.map(function (p) { return '<option value="' + p[0] + '">' + p[1] + '</option>'; }).join('') + '</select></div>'; }
      if (ty === 'ta') return '<div class="' + w + '"><label>' + lab + '</label><textarea id="' + id + '"></textarea></div>';
      if (ty === 'chk') return '<div class="' + w + '" style="display:flex;align-items:center;gap:8px;padding-top:18px"><input type="checkbox" id="' + id + '" style="width:auto;min-height:auto"><label style="margin:0">' + lab + '</label></div>';
      var t = ty === 'num' ? 'number' : ty === 'date' ? 'date' : 'text';
      return '<div class="' + w + '"><label>' + lab + (req ? ' *' : '') + '</label><input type="' + t + '" id="' + id + '"></div>';
    }
    var curEnt = null, curRow = null, curReload = null;
    function closeSheet() { ov.classList.remove('open'); var b = ov.querySelector('[data-save]'); b.textContent = 'Lưu'; b.disabled = false; }
    function edit(ent, row) {
      curEnt = ent; curRow = row; curReload = { goithau: loadGT, hopdong: loadHD, phuluc: function () { loadSub('phuluc'); }, dotthanhtoan: function () { taiDot(); } }[ent];
      var names = { goithau: 'gói thầu', hopdong: 'hợp đồng', phuluc: 'phụ lục', dotthanhtoan: 'đợt thanh toán' };
      ov.querySelector('[data-title]').textContent = (row ? 'Sửa ' : 'Thêm ') + names[ent];
      ov.querySelector('[data-body]').innerHTML = F[ent].map(fieldHtml).join('');
      F[ent].forEach(function (f) { var k = f[0], ty = f[2], e = document.getElementById('fdt_' + k); if (!e) return; var v = row ? row[k] : null;
        if (ty === 'chk') e.checked = !!v; else if (ty === 'date') e.value = v ? String(v).substring(0, 10) : ''; else e.value = (v == null ? '' : v); });
      ov.querySelector('[data-save]').textContent = 'Lưu'; ov.querySelector('[data-save]').onclick = save; ov.classList.add('open');
    }
    function save() {
      var b = { Ent: curEnt, Id: curRow ? curRow.Id : '', DuAnId: duAnId };
      if (curEnt === 'hopdong') b.GoiThauId = GT.Id;
      if (curEnt === 'phuluc' || curEnt === 'dotthanhtoan') b.HopDongId = HD.Id;
      F[curEnt].forEach(function (f) { var k = f[0], ty = f[2], e = document.getElementById('fdt_' + k); if (!e) return;
        var v = ty === 'chk' ? (e.checked ? 'true' : 'false') : (e.value === '' ? null : e.value);
        if (v !== null && NUM[k]) v = Number(v); b[k] = v; });
      if (curEnt === 'goithau' && !b.TenGoiThau) { msg('Nhập tên gói thầu'); return; }
      post(SAVE_ACT[curEnt], b).then(function () { closeSheet(); msg('Đã lưu'); if (curReload) curReload(); }).catch(function (e) { msg('Lỗi: ' + e.message); });
    }
    function del(ent, row, reload) {
      ov.querySelector('[data-title]').textContent = 'Xóa?';
      ov.querySelector('[data-body]').innerHTML = '<div class="full" style="color:var(--mut)">Xóa mục này (đánh dấu đã xóa)? Không thể hoàn tác.</div>';
      var sv = ov.querySelector('[data-save]'); sv.textContent = 'Xóa'; ov.classList.add('open');
      sv.onclick = function () { post(DEL_ACT[ent], { Ent: ent, Id: row.Id }).then(function () { closeSheet(); msg('Đã xóa'); if (reload) reload(); }).catch(function (e) { msg('Lỗi: ' + e.message); }); };
    }
    // Phase 9 (30/11/2026): Lập đợt T&M — giờ công đã duyệt (màn Duyệt giờ công) × đơn giá giờ của hợp đồng
    function lapDotTM() {
      if (!HD) return;
      var n = new Date(), a = new Date(n.getFullYear(), n.getMonth() - 1, 1), z = new Date(n.getFullYear(), n.getMonth(), 0);
      var f = function (d) { return d.getFullYear() + '-' + ('0' + (d.getMonth() + 1)).slice(-2) + '-' + ('0' + d.getDate()).slice(-2); };
      ov.querySelector('[data-title]').textContent = 'Lập đợt T&M — ' + (HD.SoHopDong || HD.TenHopDong || 'hợp đồng');
      ov.querySelector('[data-body]').innerHTML = '<div><label>Từ ngày *</label><input type="date" id="tm_tu" value="' + f(a) + '"></div><div><label>Đến ngày *</label><input type="date" id="tm_den" value="' + f(z) + '"></div>' +
        '<div class="full" id="tm_kq" style="background:var(--soft,#f6f8fb);border-radius:10px;padding:10px 12px;font-size:.88rem">Đang tính…</div>' +
        '<div class="full" style="font-size:.8rem;color:var(--mut)">Chỉ gom giờ <b>đã duyệt</b> và <b>chưa lập đợt</b> của dự án trong kỳ. Xóa đợt thì giờ được trả lại để lập lại. <a href="/QuanLyCongViec/DuyetGioCong" target="_blank" rel="noopener">Mở màn Duyệt giờ công ›</a></div>';
      var sv = ov.querySelector('[data-save]'); sv.textContent = 'Lập đợt'; sv.disabled = true; ov.classList.add('open');
      function tinh(ghi) {
        var tu = document.getElementById('tm_tu').value, den = document.getElementById('tm_den').value, kq = document.getElementById('tm_kq');
        if (!tu || !den) { kq.textContent = 'Chọn kỳ.'; sv.disabled = true; return; }
        sv.disabled = true;
        return post('DauThau_HopDong_LapDotTM', { HopDongId: HD.Id, TuNgay: tu, DenNgay: den, XemTruoc: ghi ? 'false' : 'true' }).then(function (d) {
          d = d || {};
          if (ghi) { sv.disabled = false; closeSheet(); msg('Đã lập đợt: ' + vnd(d.SoTien)); loadSub('dotthanhtoan'); return; }
          kq.innerHTML = d.SoDong ? ('<b>' + Number(d.SoGio || 0).toLocaleString('vi-VN') + ' giờ</b> × ' + vnd(d.DonGiaGio) + '/giờ = <b style="font-size:1.05rem">' + vnd(d.SoTien) + '</b> <span style="color:var(--mut)">(' + d.SoDong + ' dòng giờ công)</span>')
            : ('<span style="color:#b45309">' + (d.ThongBao || 'Không có giờ công đã duyệt nào chưa lập đợt trong kỳ.') + '</span>');
          sv.disabled = !d.SoDong;
        }).catch(function (e) { kq.innerHTML = '<span style="color:var(--color-danger-text, #b91c1c)">' + e.message + '</span>'; sv.disabled = !ghi; });
      }
      document.getElementById('tm_tu').onchange = function () { tinh(false); }; document.getElementById('tm_den').onchange = function () { tinh(false); };
      sv.onclick = function () { tinh(true); };
      tinh(false);
    }
    $('[data-tm]').onclick = lapDotTM;
    // Xuất HĐ từ đợt: hóa đơn bán ra NHÁP (người mua = chủ đầu tư), sang Hóa đơn điện tử để cấp số/ký
    function xuatHD(r) {
      if (r.SoHoaDon || r.NgayXuatHoaDon) { moHD(); return; }
      ov.querySelector('[data-title]').textContent = 'Xuất hóa đơn — Đợt ' + (r.SoDot != null ? r.SoDot : '') + (r.TenDot ? ' · ' + r.TenDot : '');
      ov.querySelector('[data-body]').innerHTML = '<div><label>Thuế suất GTGT</label><select id="xh_ts"><option value="10">10%</option><option value="8">8%</option><option value="5">5%</option><option value="0">0%</option></select></div>' +
        '<div><label>Ngày lập</label><input type="date" id="xh_ngay" value="' + new Date().toISOString().slice(0, 10) + '"></div>' +
        '<div class="full" style="display:flex;align-items:center;gap:8px"><input type="checkbox" id="xh_gom" checked style="width:auto;min-height:auto"><label for="xh_gom" style="margin:0">Số tiền đợt (' + vnd(r.SoTien) + ') đã gồm thuế GTGT</label></div>' +
        '<div class="full" id="xh_kq" style="background:var(--soft,#f6f8fb);border-radius:10px;padding:10px 12px;font-size:.88rem"></div>' +
        '<div class="full" style="font-size:.8rem;color:var(--mut)">Hóa đơn được lập ở trạng thái <b>Nháp</b>, người mua là chủ đầu tư dự án. Cấp số / ký / gửi CQT tại phân hệ Hóa đơn điện tử; khi có số HĐ, đợt này tự cập nhật.</div>';
      function tinh() { var ts = Number(document.getElementById('xh_ts').value), gom = document.getElementById('xh_gom').checked, t = Number(r.SoTien || 0);
        var truoc = gom ? Math.round(t / (1 + ts / 100)) : Math.round(t), thue = gom ? Math.round(t) - truoc : Math.round(truoc * ts / 100);
        document.getElementById('xh_kq').innerHTML = 'Trước thuế <b>' + vnd(truoc) + '</b> + Thuế ' + ts + '% <b>' + vnd(thue) + '</b> = <b style="font-size:1.05rem">' + vnd(truoc + thue) + '</b>'; }
      document.getElementById('xh_ts').onchange = tinh; document.getElementById('xh_gom').onchange = tinh; tinh();
      var sv = ov.querySelector('[data-save]'); sv.textContent = 'Lập hóa đơn'; sv.disabled = false; ov.classList.add('open');
      sv.onclick = function () {
        sv.disabled = true;
        post('DauThau_DotThanhToan_XuatHoaDon', { DotThanhToanId: r.Id, ThueSuat: document.getElementById('xh_ts').value, DaGomThue: document.getElementById('xh_gom').checked ? 'true' : 'false', NgayLap: document.getElementById('xh_ngay').value })
          .then(function (d) { closeSheet(); msg(d && d.DaCo ? 'Đợt này đã có hóa đơn' : 'Đã lập hóa đơn nháp'); loadSub('dotthanhtoan'); moHD(); })
          .catch(function (e) { sv.disabled = false; msg('Lỗi: ' + e.message); });
      };
    }
    // ===== Phase 16: thu trước trọn gói / tạm ứng — cấn trừ dần =====
    var TT = null;
    function taiDot() { return loadTT().then(function () { loadSub('dotthanhtoan'); }, function () { loadSub('dotthanhtoan'); }); }
    function loadTT() {
      if (!HD) return Promise.resolve();
      var id = HD.Id; TT = null;
      return post('DauThau_ThuTruoc_DuLieu', { HopDongId: id }).then(function (d) {
        if (!HD || HD.Id !== id) return;
        d = d || {}; var map = {};
        (d.Dot || []).forEach(function (x) { map[String(x.Id).toLowerCase()] = x; });
        TT = { d: d, dot: map, soDu: Number(d.SoDu || 0) };
        $('[data-tt-sum]').innerHTML = 'Đã thu trước <b>' + vnd(d.TongThuTruoc || 0) + '</b> · đã cấn trừ <b>' + vnd(d.TongCanTru || 0) + '</b> · số dư <b style="color:' + (TT.soDu > 0 ? '#b45309' : 'inherit') + '">' + vnd(TT.soDu) + '</b>';
        $('[data-tt-auto]').disabled = !(TT.soDu > 0);
        var L = $('[data-tt-l]'); L.innerHTML = '';
        var rows = d.Dong || [];
        if (!rows.length) { L.innerHTML = '<div class="empty" style="padding:6px 0">Chưa gắn phiếu thu nào cho hợp đồng.</div>'; return; }
        var t = el('table'); t.style.cssText = 'width:100%;border-collapse:collapse;font-size:.84rem';
        t.innerHTML = '<thead><tr style="color:var(--mut);text-align:left"><th style="padding:3px 4px">Ngày</th><th>Loại</th><th>Chứng từ</th><th style="text-align:right">Số tiền</th><th></th></tr></thead>';
        var tb = el('tbody');
        rows.forEach(function (x) {
          var tr = el('tr'); tr.style.borderTop = '1px solid var(--line,#eef1f5)';
          var ct = x.Loai === 'THU' ? ('Phiếu thu ' + (x.SoPhieu || '') + (x.IsDuyet ? '' : ' <span class="pill w" title="Phiếu thu chưa duyệt nên chưa ghi sổ">chưa duyệt</span>') + (x.NoiDungThu ? ' — ' + x.NoiDungThu : ''))
                                    : ('Đợt ' + (x.SoDot != null ? x.SoDot : '') + (x.TenDot ? ' — ' + x.TenDot : ''));
          tr.innerHTML = '<td style="padding:4px">' + dmy(x.Ngay) + '</td><td>' + (x.Loai === 'THU' ? '<span class="pill g">Thu trước</span>' : '<span class="pill">Cấn trừ</span>') + '</td><td>' + ct + (x.GhiChu ? ' <i style="color:var(--mut)">(' + x.GhiChu + ')</i>' : '') + '</td>' +
            '<td style="text-align:right;font-weight:600">' + (x.Loai === 'THU' ? '' : '−') + vnd(x.SoTien) + '</td><td style="text-align:right"><button class="ic rm" title="Xóa dòng">' + DELI + '</button></td>';
          tr.querySelector('.rm').onclick = function () { xoaTT(x); };
          tb.appendChild(tr);
        });
        t.appendChild(tb); L.appendChild(t);
      }).catch(function (e) { TT = null; $('[data-tt-sum]').textContent = ''; $('[data-tt-l]').innerHTML = '<div class="empty" style="padding:6px 0">' + e.message + '</div>'; throw e; });
    }
    function sau(m) { closeSheet(); msg(m); taiDot(); }
    function ganPT() {
      if (!HD) return;
      var ds = (TT && TT.d.PhieuThu) || [];
      ov.querySelector('[data-title]').textContent = 'Gắn phiếu thu — ' + (HD.SoHopDong || HD.TenHopDong || 'hợp đồng');
      ov.querySelector('[data-body]').innerHTML = !ds.length ? '<div class="full" style="color:var(--mut)">Dự án chưa có phiếu thu nào còn số tiền chưa gắn. Lập phiếu thu ở Tài chính › Quản lý thu (chọn đúng dự án) rồi quay lại.</div>' :
        '<div class="full"><label>Phiếu thu *</label><select id="tt_pt">' + ds.map(function (p) { return '<option value="' + p.Id + '" data-con="' + p.ConLai + '">' + dmy(p.Ngay) + ' · ' + (p.SoPhieu || '(chưa số)') + ' · còn ' + vnd(p.ConLai) + (p.IsDuyet ? '' : ' · chưa duyệt') + (p.NoiDungThu ? ' — ' + p.NoiDungThu : '') + '</option>'; }).join('') + '</select></div>' +
        '<div><label>Số tiền gắn</label><input type="number" id="tt_st" min="0"></div><div><label>Ghi chú</label><input type="text" id="tt_gc" placeholder="VD: tạm ứng 30% HĐ"></div>' +
        '<div class="full" style="font-size:.8rem;color:var(--mut)">Để trống số tiền = gắn toàn bộ phần còn lại của phiếu. Phiếu thu cần được duyệt để ghi sổ (Nợ 111/112 / Có 131).</div>';
      var sv = ov.querySelector('[data-save]'); sv.textContent = 'Gắn'; sv.disabled = !ds.length; ov.classList.add('open');
      var se = document.getElementById('tt_pt'), st = document.getElementById('tt_st');
      if (se) { var dat = function () { st.placeholder = Number(se.selectedOptions[0].getAttribute('data-con')).toLocaleString('vi-VN'); }; se.onchange = dat; dat(); }
      sv.onclick = function () {
        sv.disabled = true;
        post('DauThau_ThuTruoc_GanPhieuThu', { HopDongId: HD.Id, PhieuThuId: se.value, SoTien: st.value, GhiChu: document.getElementById('tt_gc').value })
          .then(function (d) { sau('Đã gắn ' + vnd(d && d.SoTien) + ' thu trước'); }).catch(function (e) { sv.disabled = false; msg('Lỗi: ' + e.message); });
      };
    }
    function canTru(r, tt) {
      if (!HD || !TT) return;
      var con = tt ? Number(tt.ConLai) : Number(r ? r.SoTien || 0 : 0), toiDa = r ? Math.min(TT.soDu, con) : TT.soDu;
      ov.querySelector('[data-title]').textContent = r ? ('Cấn trừ thu trước — Đợt ' + (r.SoDot != null ? r.SoDot : '') + (r.TenDot ? ' · ' + r.TenDot : '')) : 'Cấn trừ tự động';
      ov.querySelector('[data-body]').innerHTML =
        '<div class="full" style="background:var(--soft,#f6f8fb);border-radius:10px;padding:10px 12px;font-size:.88rem">Số dư thu trước <b>' + vnd(TT.soDu) + '</b>' + (r ? ' · đợt còn phải thu <b>' + vnd(con) + '</b>' : '') + '</div>' +
        '<div><label>Số tiền cấn trừ</label><input type="number" id="ct_st" min="0" placeholder="' + toiDa.toLocaleString('vi-VN') + '"></div><div><label>Ngày cấn trừ</label><input type="date" id="ct_ng" value="' + new Date().toISOString().slice(0, 10) + '"></div>' +
        '<div class="full"><label>Ghi chú</label><input type="text" id="ct_gc"></div>' +
        '<div class="full" style="font-size:.8rem;color:var(--mut)">' + (r ? 'Để trống = trừ tối đa (' + vnd(toiDa) + ').' : 'Trừ lần lượt theo thứ tự đợt vào các đợt <b>đã nghiệm thu hoặc đã có số HĐ</b> mà chưa thanh toán. Để trống = dùng hết số dư.') + ' Đợt trừ đủ sẽ chuyển “Đã thanh toán”.</div>';
      var sv = ov.querySelector('[data-save]'); sv.textContent = 'Cấn trừ'; sv.disabled = false; ov.classList.add('open');
      sv.onclick = function () {
        sv.disabled = true;
        post('DauThau_ThuTruoc_CanTru', { HopDongId: HD.Id, DotThanhToanId: r ? r.Id : '', SoTien: document.getElementById('ct_st').value, Ngay: document.getElementById('ct_ng').value, GhiChu: document.getElementById('ct_gc').value })
          .then(function (d) { d = d || {}; sau('Đã cấn trừ ' + vnd(d.SoTien) + ' vào ' + (d.SoDot || 0) + ' đợt · số dư còn ' + vnd(d.SoDuConLai)); })
          .catch(function (e) { sv.disabled = false; msg('Lỗi: ' + e.message); });
      };
    }
    function xoaTT(x) {
      ov.querySelector('[data-title]').textContent = 'Xóa dòng ' + (x.Loai === 'THU' ? 'thu trước' : 'cấn trừ') + '?';
      ov.querySelector('[data-body]').innerHTML = '<div class="full" style="color:var(--mut)">' + (x.Loai === 'THU' ? 'Bỏ gắn ' + vnd(x.SoTien) + ' của phiếu thu khỏi hợp đồng (phiếu thu vẫn giữ nguyên). Không xóa được nếu số tiền đã cấn trừ vào đợt.' : 'Hủy cấn trừ ' + vnd(x.SoTien) + '. Đợt chưa đủ tiền sẽ trở lại “Chưa thanh toán”.') + '</div>';
      var sv = ov.querySelector('[data-save]'); sv.textContent = 'Xóa'; sv.disabled = false; ov.classList.add('open');
      sv.onclick = function () { sv.disabled = true; post('DauThau_ThuTruoc_Xoa', { Id: x.Id }).then(function () { sau('Đã xóa'); }).catch(function (e) { sv.disabled = false; msg('Lỗi: ' + e.message); }); };
    }
    function qrDot(r, tt) {
      var con = tt ? Number(tt.ConLai) : Number(r.SoTien || 0);
      window.SBVietQR.open({
        tieuDe: 'VietQR — ' + (HD.SoHopDong || 'HĐ') + ' · Đợt ' + (r.SoDot != null ? r.SoDot : ''),
        soTien: con > 0 ? con : 0, noiDung: 'TT ' + (HD.SoHopDong || '') + ' DOT ' + (r.SoDot != null ? r.SoDot : ''),
        taiTaiKhoan: function () { return post('DauThau_TaiKhoanNhan', {}); }
      });
    }
    $('[data-tt-gan]').onclick = ganPT;
    $('[data-tt-auto]').onclick = function () { canTru(null, null); };
    function moHD() { var u = '/HoaDonDienTu/Index'; try { if (window.top.openKeToan) { window.top.openKeToan(u); return; } } catch (e) { } window.open(u, '_blank'); }
    host.querySelectorAll('[data-add]').forEach(function (btn) { btn.onclick = function () { edit(btn.getAttribute('data-add'), null); }; });
    ov.querySelector('[data-x]').onclick = closeSheet; ov.querySelector('[data-cancel]').onclick = closeSheet;
    if (window.SBMac) SBMac.gan(ov.querySelector('.sheet-h'), { dong: function () { ov.querySelector('.sheet').classList.remove('sb-mac-max'); closeSheet(); }, hop: ov.querySelector('.sheet'), an: ov.querySelector('[data-x]') });   // nút kiểu macOS
    ov.onclick = function (e) { if (e.target === ov) closeSheet(); };

    // ===== Phase 18: báo giá gắn dự án (KH_BAOGIA.DuAnId) — mở / tạo ở màn CRM (sb-baogia-mau: mẫu công văn / tiêu đề thư) =====
    var TT_BG = { 1: ['Nháp', ''], 2: ['Đã gửi', 'w'], 3: ['Chấp nhận', 'g'], 4: ['Từ chối', 'd'], 5: ['Hết hạn', 'd'] };
    function moCrm(q) { window.open('/QuanLyDuAn/CoHoi?' + q, '_blank'); }
    var BG_HD = {};   // HopDongId → báo giá đã sinh ra hợp đồng (thẻ hợp đồng hiện "Từ báo giá …")
    function loadBG() {
      fetch(BASE + 'Crm_BaoGia/list', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest' }, body: JSON.stringify({ DuAnId: duAnId }) })
        .then(function (r) { return r.json(); }).then(function (j) {
          if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || 'Lỗi');
          var rows = j.Data || [], L = $('[data-l="baogia"]'); L.innerHTML = '';
          var coMoi = false; rows.forEach(function (r) { var k = r.HopDongId && String(r.HopDongId).toLowerCase(); if (k && !BG_HD[k]) { BG_HD[k] = r; coMoi = true; } });
          if (coMoi && GT && !$('[data-s="hd"]').classList.contains('off')) loadHD();
          $('[data-n="bg"]').textContent = rows.length ? rows.length + ' báo giá' : ''; $('[data-e="baogia"]').hidden = rows.length > 0;
          rows.forEach(function (r) {
            var c = el('div', 'card'); c.title = 'Mở báo giá (xem, sửa, xuất PDF / gửi email)';
            c.innerHTML = pill(TT_BG, r.TrangThai) + '<div class="t">' + (r.SoBaoGia || '') + ' — ' + (r.TieuDe || '') + '</div>' +
              '<div class="kv"><span>Khách: <b>' + (r.KhachHang || '—') + '</b></span><span>Tổng: <b>' + vnd(r.TongCong) + '</b></span><span>Ngày: <b>' + dmy(r.NgayBaoGia) + '</b></span>' + (r.HopDongId ? '<span class="pill g">Đã thành hợp đồng</span>' : '') + '</div>';
            var nx = el('div'); nx.style.cssText = 'margin-top:8px;display:flex;gap:6px';
            nx.innerHTML = '<button type="button" class="btn sm" data-xuat title="Xem trước mẫu in · In · PDF · gửi email cho khách — ngay tại dự án">🖨 Xuất báo giá</button>';
            c.appendChild(nx);
            c.onclick = function (ev) { var x = ev.target.closest('[data-xuat]'); if (x) { ev.stopPropagation(); xuatBG(r, x); return; } moCrm('baogia=' + r.Id); };
            L.appendChild(c);
          });
        }).catch(function () { $('[data-s="bg"]').style.display = 'none'; });   // không có quyền CRM → ẩn khối
    }
    // Xuất báo giá ngay trong dự án: mẫu in tự động (sb-baogia-mau.js — nạp khi cần), cùng API Crm_BaoGia của màn Cơ hội
    function goiBG(id, d) {
      return fetch(BASE + 'Crm_BaoGia/' + id, { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest' }, body: JSON.stringify(d || {}) })
        .then(function (r) { return r.json(); }).then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || 'Lỗi máy chủ'); return j.Data; });
    }
    function napMau() {
      if (window.SBBaoGiaMau) return Promise.resolve();
      return new Promise(function (ok, loi) { var sc = document.createElement('script'); sc.src = '/js/sb-baogia-mau.js?v=' + Date.now().toString(36).slice(0, 5); sc.onload = ok; sc.onerror = function () { loi(new Error('Không nạp được mẫu báo giá')); }; document.head.appendChild(sc); });
    }
    function xuatBG(r, nut) {
      if (nut.disabled) return; nut.disabled = true; var cu = nut.textContent; nut.textContent = 'Đang chuẩn bị…';
      Promise.all([napMau(), goiBG('chitiet', { Id: r.Id })]).then(function (kq) {
        var d = kq[1];
        window.SBBaoGiaMau.mo({ duLieu: d, goi: goiBG, quyenSua: true,
          sauGuiEmail: function () { if (d.BaoGia && d.BaoGia.TrangThai === 1) goiBG('trangthai', { Id: r.Id, TrangThai: 2 }).then(function () { msg('Báo giá chuyển sang Đã gửi'); loadBG(); }).catch(function () { }); } });
      }).catch(function (e) { msg(e.message || e); }).then(function () { nut.disabled = false; nut.textContent = cu; });
    }
    $('[data-bg-tao]').onclick = function () { moCrm('duAn=' + duAnId); };
    loadBG();

    // init
    post('DauThau_LoaiHopDong', {}).then(function (d) { loaihd = d || []; }).catch(function () { });
    loadGT();
  }

  window.SBDauThauApp = {
    mount: function (host, duAnId) {
      if (typeof host === 'string') host = document.querySelector(host);
      if (!host) return;
      if (!duAnId) { var idEl = document.getElementById('Id'); duAnId = idEl ? idEl.value : ''; }
      if (!duAnId) { host.innerHTML = '<div class="sbdt"><div class="empty">Chưa xác định dự án (thiếu DuAnId).</div></div>'; return; }
      SBDauThau(host, duAnId);
    }
  };
})();

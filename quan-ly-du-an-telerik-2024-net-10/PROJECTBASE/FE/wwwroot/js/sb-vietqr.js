/* SBVietQR (30/11/2026) — mã QR chuyển khoản VietQR (chuẩn NAPAS 247 / EMVCo) tạo HOÀN TOÀN tại trình duyệt.
   Không gọi dịch vụ ngoài: payload EMVCo + CRC16-CCITT tự dựng, ảnh vẽ bằng Kendo QRCode (đã có trong _Layout).
   Tài khoản nhận lấy từ danh mục "Tài khoản chuyển" (DM_TAIKHOANCHUYEN + DM_NGANHANG); mã BIN NAPAS theo mã ngân hàng.
   Dùng: SBVietQR.open({ soTien, noiDung, tieuDe, taiTaiKhoan: () => Promise<[{SoTaiKhoan, ChuTaiKhoan, MaNganHang, TenNganHang, TenChiNhanh}]> }) */
(function () {
  // Mã BIN NAPAS theo mã (Ma) / tên viết tắt trong DM_NGANHANG — thêm ngân hàng mới vào đây nếu danh mục có thêm.
  var BIN = {
    VCB: '970436', VIETCOMBANK: '970436', BIDV: '970418', VTB: '970415', CTG: '970415', VIETINBANK: '970415',
    AGRI: '970405', AGRIBANK: '970405', VBA: '970405', ACB: '970416', MBB: '970422', MB: '970422', MBBANK: '970422',
    TECH: '970407', TCB: '970407', TECHCOMBANK: '970407', STB: '970403', SACOMBANK: '970403', VIB: '970441',
    VPB: '970432', VPBANK: '970432', TPB: '970423', TPBANK: '970423', SHB: '970443', HDB: '970437', HDBANK: '970437',
    MSB: '970426', OCB: '970448', SCB: '970429', EIB: '970431', EXIMBANK: '970431', SEAB: '970440', SEABANK: '970440',
    LPB: '970449', LPBANK: '970449', VAB: '970427', NAB: '970428', BAB: '970409', ABB: '970425', PGB: '970430', KLB: '970452',
    VCCB: '970454', BVB: '970438', NCB: '970419', SGICB: '970400', PVCB: '970412', CAKE: '546034', TIMO: '963388'
  };
  function binOf(tk) {
    var ks = [tk.MaBin, tk.MaNganHang, tk.TenVietTat].filter(Boolean);
    for (var i = 0; i < ks.length; i++) { var k = String(ks[i]).trim().toUpperCase().replace(/\s+/g, ''); if (/^\d{6}$/.test(k)) return k; if (BIN[k]) return BIN[k]; }
    return null;
  }
  function tlv(id, v) { v = String(v); return id + ('0' + v.length).slice(-2) + v; }
  function crc16(s) { // CRC-16/CCITT-FALSE (poly 0x1021, init 0xFFFF) — "123456789" → 29B1
    var c = 0xFFFF;
    for (var i = 0; i < s.length; i++) { c ^= s.charCodeAt(i) << 8; for (var j = 0; j < 8; j++) c = (c & 0x8000) ? ((c << 1) ^ 0x1021) & 0xFFFF : (c << 1) & 0xFFFF; }
    return ('000' + c.toString(16).toUpperCase()).slice(-4);
  }
  // Nội dung CK: bỏ dấu, chỉ chữ số + khoảng trắng, tối đa 50 ký tự (nhiều ngân hàng cắt dài hơn).
  function boDau(s) {
    return String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D')
      .replace(/[^A-Za-z0-9 ]+/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 50);
  }
  function payload(bin, soTk, soTien, noiDung) {
    if (!/^\d{6}$/.test(bin || '')) throw new Error('Thiếu mã BIN ngân hàng');
    soTk = String(soTk || '').replace(/\s+/g, '');
    if (!/^[0-9A-Za-z]{1,19}$/.test(soTk)) throw new Error('Số tài khoản không hợp lệ');
    var tien = Math.round(Number(soTien || 0));
    var p = tlv('00', '01') + tlv('01', tien > 0 ? '12' : '11') +
      tlv('38', tlv('00', 'A000000727') + tlv('01', tlv('00', bin) + tlv('01', soTk)) + tlv('02', 'QRIBFTTA')) +
      tlv('53', '704') + (tien > 0 ? tlv('54', String(tien)) : '') + tlv('58', 'VN');
    var nd = boDau(noiDung); if (nd) p += tlv('62', tlv('08', nd));
    p += '6304'; return p + crc16(p);
  }

  var CSS = '.sbqr-ov{position:fixed;inset:0;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;z-index:20050}' +
    '.sbqr{background:var(--bg-card, #fff);border-radius:16px;width:min(420px,94vw);box-shadow:0 20px 60px rgba(0,0,0,.25);font:14px/1.45 system-ui,-apple-system,Segoe UI,sans-serif;color:var(--text-main, #0f172a);overflow:hidden}' +
    '.sbqr-h{display:flex;align-items:center;padding:12px 16px;border-bottom:1px solid var(--border-color, #eef1f5)}.sbqr-h b{flex:1;font-size:15px}.sbqr-h button{border:0;background:none;font-size:18px;cursor:pointer;color:var(--text-muted, #64748b)}' +
    '.sbqr-b{padding:14px 16px}.sbqr-qr{width:240px;height:240px;margin:4px auto 10px}.sbqr-kv{display:grid;grid-template-columns:110px 1fr;gap:4px 10px;font-size:13px}.sbqr-kv span{color:var(--text-muted, #64748b)}' +
    '.sbqr-b select{width:100%;padding:6px 8px;border:1px solid var(--border-color-second, #d6dbe3);border-radius:8px;margin-bottom:10px}.sbqr-f{display:flex;gap:8px;justify-content:flex-end;padding:10px 16px;border-top:1px solid var(--border-color, #eef1f5)}' +
    '.sbqr-f button{border:1px solid var(--border-color-second, #d6dbe3);background:var(--bg-card, #fff);border-radius:8px;padding:6px 12px;cursor:pointer}.sbqr-f .pri{background:var(--primary-color, #0f62fe);border-color:var(--primary-color, #0f62fe);color:#fff}' +
    '.sbqr-warn{background:#fff7ed;color:#9a3412;border-radius:10px;padding:10px 12px;font-size:13px}';
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function vnd(n) { return Math.round(Number(n || 0)).toLocaleString('vi-VN') + ' ₫'; }

  function open(o) {
    o = o || {};
    if (!document.getElementById('sbqr-css')) { var st = document.createElement('style'); st.id = 'sbqr-css'; st.textContent = CSS; document.head.appendChild(st); }
    var ov = document.createElement('div'); ov.className = 'sbqr-ov';
    ov.innerHTML = '<div class="sbqr"><div class="sbqr-h"><b>' + esc(o.tieuDe || 'QR chuyển khoản') + '</b><button type="button" data-x>✕</button></div><div class="sbqr-b" data-b>Đang tải tài khoản nhận…</div>' +
      '<div class="sbqr-f"><button type="button" data-copy hidden>Sao chép nội dung CK</button><button type="button" class="pri" data-png hidden>Tải ảnh QR</button><button type="button" data-x>Đóng</button></div></div>';
    document.body.appendChild(ov);
    function dong() { var w = ov.querySelector('.sbqr-qr'); try { if (w && window.jQuery) { var k = jQuery(w).data('kendoQRCode'); if (k) k.destroy(); } } catch (e) { } ov.remove(); }
    ov.querySelectorAll('[data-x]').forEach(function (b) { b.onclick = dong; });
    ov.onclick = function (e) { if (e.target === ov) dong(); };
    var B = ov.querySelector('[data-b]'), nd = boDau(o.noiDung);
    Promise.resolve(o.taiTaiKhoan ? o.taiTaiKhoan() : []).then(function (ds) {
      ds = (ds || []).filter(function (t) { return t && t.SoTaiKhoan; });
      if (!ds.length) { B.innerHTML = '<div class="sbqr-warn">Chưa có tài khoản nhận tiền. Khai báo tại <b>Danh mục › Tài khoản chuyển</b> (ngân hàng + số tài khoản + chủ tài khoản) rồi mở lại.</div>'; return; }
      B.innerHTML = (ds.length > 1 ? '<select data-tk>' + ds.map(function (t, i) { return '<option value="' + i + '">' + esc((t.TenVietTat || t.MaNganHang || '') + ' · ' + t.SoTaiKhoan + ' · ' + (t.ChuTaiKhoan || '')) + '</option>'; }).join('') + '</select>' : '') +
        '<div class="sbqr-qr" data-qr></div><div class="sbqr-kv" data-kv></div>';
      function ve(i) {
        var t = ds[i], bin = binOf(t), Q = B.querySelector('[data-qr]'), kv = B.querySelector('[data-kv]');
        kv.innerHTML = '<span>Ngân hàng</span><b>' + esc(t.TenVietTat || t.TenNganHang || t.MaNganHang || '') + '</b><span>Số tài khoản</span><b>' + esc(t.SoTaiKhoan) + '</b>' +
          '<span>Chủ tài khoản</span><b>' + esc(t.ChuTaiKhoan || '') + '</b>' + (o.soTien > 0 ? '<span>Số tiền</span><b>' + vnd(o.soTien) + '</b>' : '') + (nd ? '<span>Nội dung</span><b>' + esc(nd) + '</b>' : '');
        var p;
        try { p = payload(bin, t.SoTaiKhoan, o.soTien, nd); }
        catch (e) { Q.style.height = 'auto'; Q.innerHTML = '<div class="sbqr-warn">' + esc(e.message) + (bin ? '' : ' — mã ngân hàng "' + esc(t.MaNganHang || '') + '" chưa có trong bảng BIN của sb-vietqr.js.') + '</div>'; return; }
        Q.style.height = '240px'; Q.innerHTML = '';
        if (window.jQuery && jQuery.fn.kendoQRCode) {
          var old = jQuery(Q).data('kendoQRCode'); if (old) old.destroy();
          jQuery(Q).kendoQRCode({ value: p, errorCorrection: 'M', size: 240, padding: 8, renderAs: 'canvas', border: { width: 0 } });
        } else { Q.style.height = 'auto'; Q.innerHTML = '<div class="sbqr-warn">Trang chưa nạp Kendo QRCode — chuỗi VietQR:<br><code style="word-break:break-all">' + esc(p) + '</code></div>'; }
        Q.setAttribute('data-payload', p);
      }
      var se = B.querySelector('[data-tk]'); if (se) se.onchange = function () { ve(Number(se.value)); };
      ve(0);
      var bc = ov.querySelector('[data-copy]'), bp = ov.querySelector('[data-png]');
      bc.hidden = !nd; bc.onclick = function () { if (navigator.clipboard) navigator.clipboard.writeText(nd).then(function () { bc.textContent = 'Đã sao chép'; }); };
      bp.hidden = !(window.jQuery && jQuery.fn.kendoQRCode);
      bp.onclick = function () {
        var k = jQuery(B.querySelector('[data-qr]')).data('kendoQRCode'); if (!k) return;
        k.exportImage().done(function (url) { var a = document.createElement('a'); a.href = url; a.download = 'VietQR-' + (nd || 'thanh-toan').replace(/\s+/g, '-') + '.png'; document.body.appendChild(a); a.click(); a.remove(); });
      };
    }).catch(function (e) { B.innerHTML = '<div class="sbqr-warn">Không tải được tài khoản nhận: ' + esc(e && e.message) + '</div>'; });
  }

  window.SBVietQR = { open: open, payload: payload, crc16: crc16, boDau: boDau, binOf: binOf };
})();

/* sb-ocr.js (05/12/2026) — Nút «Quét OCR» DÙNG CHUNG cho nhiều màn chứng từ.
   Khai báo: đặt khối nút kèm data-ocr (JSON) vào view, module tự gắn sự kiện (ủy quyền trên document):
     <button class="sb-ocr-nut" data-ocr='{"upload":"#uploadFileBase","map":{"ngay":"NgayChungTu","soTien":"TongThu","soCT":"SoPhieu","trichYeu":"NoiDungThu"}}'>…</button>
     <input type="file" accept="image/*" capture="environment" class="sb-ocr-file" hidden />
     <span class="sb-ocr-tt small text-muted"></span>
   - OCR bằng Tesseract.js (nạp khi cần, vie+eng); parse chung chứng từ VN.
   - 12/12/2026: Tesseract TỰ PHỤC VỤ ở /lib/tesseract (lõi + worker + dữ liệu vie/eng) — không còn CDN jsdelivr, chạy được không cần Internet (README-SmartBee.md).
   - Điền trường theo map: khóa parse → id ô (tự nhận Kendo DatePicker/Numeric/TextBox/TextArea, hoặc input/textarea thường).
   - Đính kèm: bơm ảnh scan vào Kendo Upload (upload selector, mặc định #uploadFileBase) để đi theo luồng lưu sẵn có.
     Khóa parse: ngay(Date) · soCT · soTien(=tổng sau thuế||trước thuế) · tienTruocThue · tienSauThue · vat · trichYeu · doiTac.
   Chỉ bổ sung — không đổi logic lưu/định khoản của màn.

   LÕI DÙNG CHUNG cho các module OCR riêng (Hóa đơn, Hợp đồng, Phiếu chi, Đề xuất mua hàng):
     SBOcr.ocr(file|dataURL, onProgress) → Promise<text>   (tự nạp Tesseract, nhận dạng vie+eng)
     SBOcr.docFile(file)                → Promise<{ten,loai,b64}>  (đọc base64 để đính kèm)
     SBOcr.soVN(str) · SBOcr.napTess() · SBOcr.bomUpload(file,selector,scope?) · SBOcr.parse(text)
   Các module riêng gọi lõi này, giữ phần phân tích/điền/đính kèm đặc thù của từng màn.

   TỪ 05/12: 4 module riêng (phiếu chi, hợp đồng, đề xuất mua hàng, hóa đơn điện tử) ĐÃ NHẬP HẲN vào tệp này
   (các IIFE nối tiếp bên dưới), bỏ 4 tệp sb-phieuchi-ocr.js / sb-hopdong-ocr.js / sb-dxmh-ocr.js / sb-hddt-ocr.js.
   Mỗi IIFE dùng lại lõi SBOcr ở trên, giữ nguyên API công khai (SBPhieuChiOcr/SBHopDongOcr/SBDxmhOcr/HddtOcr)
   nên handler trong các view không đổi; view chỉ cần nạp mỗi tệp sb-ocr.js này. */
(function (w, d) {
    "use strict";
    if (w.SBOcr) return;
    var _tess = null;

    function tt($wrap, msg, mau) {
        var e = $wrap && $wrap.find ? $wrap.find(".sb-ocr-tt")[0] : null; if (!e) return;
        e.className = "sb-ocr-tt small " + (mau || "text-muted"); e.innerHTML = msg || "";
    }
    var TESS = "/lib/tesseract/", TESS_V = "511";   // đổi TESS_V khi nâng phiên bản thư viện
    function duongDan() {   // đường dẫn nội bộ cho Tesseract.recognize / createWorker (màn khác dùng chung)
        var g = location.origin + TESS;
        return { workerPath: g + "worker.min.js?v=" + TESS_V, corePath: g + "core", langPath: g + "lang", gzip: true };
    }
    function napTess() {
        if (w.Tesseract) return Promise.resolve();
        if (_tess) return _tess;
        _tess = new Promise(function (ok, loi) {
            var s = d.createElement("script");
            s.src = TESS + "tesseract.min.js?v=" + TESS_V;
            s.onload = ok; s.onerror = function () { _tess = null; loi(new Error("cdn")); };
            d.head.appendChild(s);
        });
        return _tess;
    }

    function soVN(s) {
        if (!s) return 0;
        var t = String(s).replace(/[^\d.,]/g, "");
        t = t.replace(/[.,]\d{1,2}$/, "");
        return parseInt(t.replace(/\D/g, ""), 10) || 0;
    }

    // ---- LÕI nhận dạng dùng chung ----
    // Nhận File/Blob hoặc data URL/chuỗi; luôn đưa về data URL rồi recognize (giữ đúng hành vi cũ).
    function toImg(file) {
        if (typeof file === "string") return Promise.resolve(file);
        // 06/12/2026: ảnh HEIC (chụp iPhone) — Tesseract không đọc được → đổi sang JPEG trước khi nhận dạng (chỉ để đọc chữ; tệp đính kèm giữ nguyên)
        if (window.sbDoiHeic && (/heic|heif/i.test(file.type || "") || /\.(heic|heif)$/i.test(file.name || "")))
            return window.sbDoiHeic(file, 0.95).then(docDataUrl, function () { return docDataUrl(file); });
        return docDataUrl(file);
    }
    function docDataUrl(file) {
        return new Promise(function (ok) {
            var fr = new FileReader();
            fr.onload = function () { ok(String(fr.result || "")); };
            fr.readAsDataURL(file);
        });
    }
    function ocr(file, onProgress) {
        return toImg(file).then(function (img) {
            return napTess().then(function () {
                var tc = duongDan();
                return Tesseract.recognize(img, "vie+eng", {
                    workerPath: tc.workerPath, corePath: tc.corePath, langPath: tc.langPath, gzip: true,
                    logger: function (mm) {
                        if (onProgress && mm.status === "recognizing text" && mm.progress != null) onProgress(Math.round(mm.progress * 100));
                    }
                });
            });
        }).then(function (r) { return (r && r.data && r.data.text) || ""; });
    }
    // Đọc base64 (cho module đính kèm qua SBKT/BE): {ten, loai, b64}
    function docFile(file) {
        return new Promise(function (ok) {
            var fr = new FileReader();
            fr.onload = function () {
                var durl = String(fr.result || ""), i = durl.indexOf(",");
                ok({ ten: file.name, loai: file.type || "image/jpeg", b64: i >= 0 ? durl.slice(i + 1) : durl });
            };
            fr.readAsDataURL(file);
        });
    }

    function parse(text) {
        var t = (text || "").replace(/\r/g, " "), ra = {}, m;
        // Ngày
        m = t.match(/ng[àa]y\s*(\d{1,2})\s*th[áa]ng\s*(\d{1,2})\s*n[ăa]m\s*(\d{4})/i);
        if (m) ra.ngay = new Date(+m[3], +m[2] - 1, +m[1]);
        else { m = t.match(/(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})/); if (m) ra.ngay = new Date(+m[3], +m[2] - 1, +m[1]); }
        // Số chứng từ / số phiếu / số văn bản / số HĐ
        m = t.match(/(?:s[ốôọo]\s*(?:ch[ứu]ng\s*t[ừu]|phi[êế]u|v[ăa]n\s*b[ảa]n|h[óo]a\s*đ[ơo]n|h[đd])\s*|h[ợo]p\s*đ[ồo]ng\s*s[ốôọo]\s*|s[ốôọo]\s*)[:\.]?\s*([0-9][0-9A-Za-zĐđ\/\.\-_]{2,30})/i);
        if (m) ra.soCT = m[1].replace(/[.\s]+$/, "");
        // Tiền hàng (trước thuế)
        m = t.match(/(?:c[ộo]ng\s*ti[êề]n\s*h[àa]ng|ti[êề]n\s*h[àa]ng|c[ộo]ng\s*ti[êề]n\s*d[ịi]ch\s*v[ụu])\s*[:\.]?\s*([0-9][0-9.,\s]{4,})/i);
        if (m) ra.tienTruocThue = soVN(m[1]);
        // Tổng cộng (sau thuế / thanh toán)
        m = t.match(/(?:t[ổo]ng\s*c[ộo]ng\s*ti[êề]n\s*thanh\s*to[áa]n|t[ổo]ng\s*ti[êề]n\s*thanh\s*to[áa]n|t[ổo]ng\s*thanh\s*to[áa]n|t[ổo]ng\s*c[ộo]ng|th[àa]nh\s*ti[êề]n|s[ốôọo]\s*ti[êề]n)\s*[:\.]?\s*([0-9][0-9.,\s]{4,})/i);
        if (m) ra.tienSauThue = soVN(m[1]);
        // % VAT
        m = t.match(/(?:thu[êe]\s*su[âấ]t\s*)?(?:gtgt|vat)\s*[:\(]?\s*(\d{1,2})\s*%/i);
        if (m) ra.vat = +m[1]; else { m = t.match(/\(\s*(\d{1,2})\s*%\s*\)/); if (m) ra.vat = +m[1]; }
        // Trích yếu / nội dung: "V/v ..."
        m = t.match(/v\/v\s*[:\.]?\s*([^\n]{5,160})/i);
        if (m) ra.trichYeu = m[1].replace(/\s+/g, " ").trim();
        // Đối tác: đơn vị bán / người bán / nhà cung cấp / cơ quan phát hành
        m = t.match(/(?:đ[ơo]n\s*v[ịi]\s*b[áa]n(?:\s*h[àa]ng)?|ng[ưu][ờo]i\s*b[áa]n|nh[àa]\s*cung\s*c[âấ]p|b[êe]n\s*b[áa]n|c[ơo]\s*quan\s*(?:ph[áa]t\s*h[àa]nh|ban\s*h[àa]nh))\b[^\n:]*[:\.]?\s*((?:c[ôo]ng\s*ty\s*)?[^\n]{3,90})/i);
        if (m) ra.doiTac = m[1].replace(/\s+/g, " ").trim();
        // số tiền tổng hợp
        ra.soTien = ra.tienSauThue || ra.tienTruocThue || 0;
        return ra;
    }

    // điền 1 ô theo loại widget (tự nhận)
    function dienO($e, val, laNgay) {
        if (!$e.length || val == null || val === "") return false;
        var w1;
        if ((w1 = $e.data("kendoDatePicker")) || (w1 = $e.data("kendoDateTimePicker"))) { w1.value(laNgay ? val : new Date(val)); w1.trigger("change"); return true; }
        if ((w1 = $e.data("kendoNumericTextBox"))) { w1.value(Number(val) || 0); w1.trigger("change"); return true; }
        if ((w1 = $e.data("kendoTextBox"))) { w1.value(String(val)); return true; }
        if ((w1 = $e.data("kendoTextArea"))) { w1.value(String(val)); return true; }
        // input / textarea thường
        $e.val(laNgay ? isoNgay(val) : String(val));
        try { $e[0].dispatchEvent(new Event("input", { bubbles: true })); $e[0].dispatchEvent(new Event("change", { bubbles: true })); } catch (e) { }
        return true;
    }
    function isoNgay(dt) { if (!(dt instanceof Date) || isNaN(dt)) return ""; return dt.getFullYear() + "-" + ("0" + (dt.getMonth() + 1)).slice(-2) + "-" + ("0" + dt.getDate()).slice(-2); }

    var TEN = { ngay: "Ngày", soCT: "Số", soTien: "Số tiền", tienTruocThue: "Tiền trước thuế", tienSauThue: "Tiền sau thuế", vat: "VAT", trichYeu: "Nội dung", doiTac: "Đối tác" };
    function dienMap(ra, map, scope) {
        var da = [], $root = scope && scope.length ? scope : $(d);
        Object.keys(map || {}).forEach(function (k) {
            if (!(k in ra)) return; var v = ra[k]; if (v == null || v === "" || v === 0) { if (k !== "soTien" && k !== "vat") return; if (!v) return; }
            var sel = map[k]; if (sel.charAt(0) !== "#" && sel.charAt(0) !== ".") sel = "#" + sel;
            var $e = $root.find(sel); if (!$e.length) $e = $(sel);
            if (dienO($e, v, k === "ngay")) da.push(TEN[k] || k);
        });
        return da;
    }

    function bomUpload(file, sel, scope) {
        try {
            var $u = (scope && scope.find(sel).length) ? scope.find(sel) : $(sel);
            var up = $u.data("kendoUpload"); if (!up || !up.wrapper) return false;
            // 16/12/2026: chọn tệp lần đầu xong, Kendo thêm ô tệp MỚI phía sau; ô đầu tiên đang giữ các tệp đã chọn → ghi vào đó là mất chúng. Luôn dùng ô đang chờ.
            var input = (up.element && up.element[0]) || up.wrapper.find("input[type=file]").last()[0];
            if (!input || typeof DataTransfer === "undefined") return false;
            var dt = new DataTransfer(); dt.items.add(file);
            input.files = dt.files; $(input).trigger("change");
            return true;
        } catch (e) { return false; }
    }

    function quet(file, cfg, $wrap) {
        if (!file || !cfg) return;
        var scope = $wrap && $wrap.closest ? $wrap.closest("form") : null;
        if (!scope || !scope.length) scope = $wrap ? $wrap.closest(".k-window-content, .modal-content, body") : null;
        var dinhKem = cfg.upload ? bomUpload(file, cfg.upload, scope) : false;
        tt($wrap, '<i class="fas fa-spinner fa-spin"></i> Đang tải bộ nhận dạng…');
        ocr(file, function (p) { tt($wrap, '<i class="fas fa-spinner fa-spin"></i> Đang quét chứng từ… ' + p + "%"); }).then(function (text) {
            var ra = parse(text), da = dienMap(ra, cfg.map, scope);
            if ($wrap && $wrap.trigger) $wrap.trigger($.Event("sb:ocr", { ra: ra, da: da }));   // màn tự điền thêm (vd. thêm dòng khoản chi) thì đẩy tên ô vào e.da
            var kem = cfg.upload ? (dinhKem ? " Bản scan đã thêm vào đính kèm — Lưu để hoàn tất." : " (Không thêm được bản scan, hãy đính kèm tay.)") : "";
            if (da.length) tt($wrap, '<i class="fas fa-circle-check"></i> Đã điền: ' + da.join(", ") + "." + kem, "text-success");
            else tt($wrap, '<i class="fas fa-triangle-exclamation"></i> Không đọc được trường nào (ảnh mờ/nghiêng). Nhập tay.' + kem, "text-danger");
        }).catch(function () { tt($wrap, '<i class="fas fa-triangle-exclamation"></i> Không tải được bộ nhận dạng (mạng chặn CDN). Nhập tay.' + (dinhKem ? " Bản scan vẫn được đính kèm." : ""), "text-danger"); });
    }

    function docCfg($nut) {
        try { return JSON.parse($nut.attr("data-ocr") || "{}"); } catch (e) { return {}; }
    }

    // ủy quyền: nút ↔ input ↔ trạng thái nằm chung 1 khối .sb-ocr-wrap (hoặc cùng cha gần nhất)
    $(d).on("click", ".sb-ocr-nut", function () {
        var $nut = $(this), $wrap = $nut.closest(".sb-ocr-wrap"); if (!$wrap.length) $wrap = $nut.parent();
        $wrap.find(".sb-ocr-file").trigger("click");
    });
    $(d).on("change", ".sb-ocr-file", function () {
        if (!(this.files && this.files[0])) return;
        var $f = $(this), $wrap = $f.closest(".sb-ocr-wrap"); if (!$wrap.length) $wrap = $f.parent();
        var $nut = $wrap.find(".sb-ocr-nut");
        quet(this.files[0], docCfg($nut), $wrap);
        this.value = "";
    });

    w.SBOcr = { quet: quet, parse: parse, ocr: ocr, docFile: docFile, soVN: soVN, napTess: napTess, duongDan: duongDan, bomUpload: bomUpload };
})(window, document);


/* ============================================================================
   Các module OCR ĐẶC THÙ theo màn — nhập vào đây (trước là 4 tệp riêng).
   Dùng lại lõi window.SBOcr ở trên; chỉ giữ phân tích/điền/đính kèm riêng của màn.
   ============================================================================ */

/* ---- Phiếu chi (Tài chính › Quản lý chi, popup PopupDetailNew) — window.SBPhieuChiOcr ----
   Điền Ngày/Diễn giải/Số HĐ + thêm 1 dòng #gridChiTietChiPhi; đính kèm: bơm Kendo Upload #uploadFileBase. */
(function (w, d) {
    "use strict";
    if (w.SBPhieuChiOcr) return;

    function tt(msg, mau) {
        var e = d.querySelector(".pcocr-tt"); if (!e) return;
        e.className = "pcocr-tt small " + (mau || "text-muted"); e.innerHTML = msg || "";
    }
    function soVN(s) { return w.SBOcr ? w.SBOcr.soVN(s) : 0; }

    // ---- phân tích hóa đơn / chứng từ chi ----
    function phanTich(text) {
        var t = (text || "").replace(/\r/g, " "), ra = {}, m;
        // Ngày: "ngày 05 tháng 12 năm 2026" hoặc dd/mm/yyyy
        m = t.match(/ng[àa]y\s*(\d{1,2})\s*th[áa]ng\s*(\d{1,2})\s*n[ăa]m\s*(\d{4})/i);
        if (m) ra.ngay = new Date(+m[3], +m[2] - 1, +m[1]);
        else { m = t.match(/(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})/); if (m) ra.ngay = new Date(+m[3], +m[2] - 1, +m[1]); }
        // Tiền hàng (trước thuế)
        m = t.match(/(?:c[ộo]ng\s*ti[êề]n\s*h[àa]ng|ti[êề]n\s*h[àa]ng|c[ộo]ng\s*ti[êề]n\s*d[ịi]ch\s*v[ụu])\s*[:\.]?\s*([0-9][0-9.,\s]{4,})/i);
        if (m) ra.tienHang = soVN(m[1]);
        // Tổng cộng (sau thuế / thanh toán)
        m = t.match(/(?:t[ổo]ng\s*c[ộo]ng\s*ti[êề]n\s*thanh\s*to[áa]n|t[ổo]ng\s*ti[êề]n\s*thanh\s*to[áa]n|t[ổo]ng\s*thanh\s*to[áa]n|t[ổo]ng\s*c[ộo]ng)\s*[:\.]?\s*([0-9][0-9.,\s]{4,})/i);
        if (m) ra.tongCong = soVN(m[1]);
        // % thuế GTGT/VAT: "Thuế suất GTGT: 10%", "VAT 8%", "(10%)"
        m = t.match(/(?:thu[êe]\s*su[âấ]t\s*)?(?:gtgt|vat)\s*[:\(]?\s*(\d{1,2})\s*%/i);
        if (m) ra.vat = +m[1];
        else { m = t.match(/\(\s*(\d{1,2})\s*%\s*\)/); if (m) ra.vat = +m[1]; }
        // Số hợp đồng (nếu có)
        m = t.match(/(?:h[ợo]p\s*đ[ồo]ng|h[đd])\s*s[ốôọo]\s*[:\.]?\s*([0-9][0-9A-Za-zĐđ\/\.\-_]{2,30})/i);
        if (m) ra.soHopDong = m[1].replace(/[.\s]+$/, "");
        // Diễn giải: đơn vị bán / người bán / tên công ty bán hàng
        m = t.match(/(?:đ[ơo]n\s*v[ịi]\s*b[áa]n(?:\s*h[àa]ng)?|ng[ưu][ờo]i\s*b[áa]n|b[êe]n\s*b[áa]n|nh[àa]\s*cung\s*c[âấ]p)\b[^\n:]*[:\.]?\s*((?:c[ôo]ng\s*ty\s*)?[^\n]{3,80})/i);
        if (m) ra.dienGiai = m[1].replace(/\s+/g, " ").trim();
        // Số hóa đơn (gợi ý ghi vào diễn giải)
        m = t.match(/(?:s[ốôọo]\s*h[óo]a\s*đ[ơo]n|s[ốôọo]\s*hd)\s*[:\.]?\s*(\d{1,10})/i);
        if (m) ra.soHoaDon = m[1];
        return ra;
    }

    function kb(id) { var e = d.getElementById(id); return e ? $(e) : null; }

    function dienText(id, v) {
        var $e = kb(id); if (!$e || v == null || v === "") return false;
        var k = $e.data("kendoTextBox");
        if (k) k.value(v); else $e.val(v);
        return true;
    }

    // thêm 1 dòng chi tiết chi phí mang số tiền (chỉ khi lưới chưa có dòng, tránh đè dữ liệu nhập tay)
    function themDongChiPhi(noiDung, tienHang, vat) {
        var grid = $("#gridChiTietChiPhi").data("kendoGrid");
        if (!grid || grid.dataSource.data().length > 0) return false;
        var beforeTax = Number(tienHang) || 0, vatP = Number(vat) || 0;
        var vatAmt = beforeTax * vatP / 100, after = beforeTax + vatAmt;
        grid.dataSource.add({
            Id: (w.kendo && kendo.guid) ? kendo.guid() : "",
            STT: 1, NoiDungChiPhi: noiDung || "Theo chứng từ đính kèm",
            DonViTinh: "", DonViTinhText: "", KhoiLuong: 1,
            DonGia: beforeTax, SoTien: beforeTax, ThanhTien: beforeTax,
            PhanTramThueVAT: vatP, TienThueVAT: vatAmt, ThanhTienSauThue: after
        });
        if (typeof w.updateSummaryAmounts === "function") w.updateSummaryAmounts();
        return true;
    }

    function dien(ra) {
        var da = [];
        // Ngày hạch toán
        if (ra.ngay && !isNaN(ra.ngay)) {
            var $dp = kb("NgayChungTu"), dp = $dp && $dp.data("kendoDatePicker");
            if (dp) { dp.value(ra.ngay); da.push("Ngày"); }
        }
        // Diễn giải (ưu tiên đơn vị bán + số hóa đơn)
        var dg = ra.dienGiai || "";
        if (ra.soHoaDon) dg = (dg ? dg + " — " : "") + "HĐ số " + ra.soHoaDon;
        if (dg) {
            if (dg.length > 500) dg = dg.slice(0, 500);
            if (dienText("NoiDungChi", dg)) {
                da.push("Diễn giải");
                var el = d.getElementById("NoiDungChi");
                if (el && typeof w.enforceDienGiaiLimit === "function") w.enforceDienGiaiLimit(el);
            }
        }
        // Số hợp đồng
        if (ra.soHopDong && dienText("SoHopDong", ra.soHopDong)) da.push("Số HĐ");
        // Số tiền → dòng chi tiết
        var tienHang = ra.tienHang, vat = ra.vat;
        if (!tienHang && ra.tongCong) {                 // chỉ có tổng cộng
            if (ra.vat) { tienHang = Math.round(ra.tongCong / (1 + ra.vat / 100)); }
            else { tienHang = ra.tongCong; vat = 0; }
        } else if (tienHang && ra.tongCong && ra.vat == null) {
            vat = tienHang > 0 ? Math.round((ra.tongCong / tienHang - 1) * 100) : 0;
        }
        if (tienHang) {
            var nd = ra.dienGiai || (ra.soHoaDon ? "Chi theo HĐ số " + ra.soHoaDon : "");
            if (themDongChiPhi(nd, tienHang, vat || 0)) da.push("Số tiền");
        }
        return da;
    }

    function quet(file) {
        if (!file || !w.SBOcr) return;
        // Bơm ảnh scan vào Kendo Upload #uploadFileBase ⇒ tự đính kèm theo luồng uploadFile() khi Lưu
        var dinhKem = w.SBOcr.bomUpload(file, "#uploadFileBase");
        tt('<i class="fas fa-spinner fa-spin"></i> Đang tải bộ nhận dạng…');
        w.SBOcr.ocr(file, function (p) { tt('<i class="fas fa-spinner fa-spin"></i> Đang quét chứng từ… ' + p + "%"); }).then(function (text) {
            var da = dien(phanTich(text));
            var kem = dinhKem ? " Bản scan đã thêm vào tệp đính kèm — Lưu để hoàn tất." : " (Không thêm được bản scan vào đính kèm, hãy đính kèm tay.)";
            if (da.length) tt('<i class="fas fa-circle-check"></i> Đã điền: ' + da.join(", ") + "." + kem, "text-success");
            else tt('<i class="fas fa-triangle-exclamation"></i> Không đọc được trường nào (ảnh mờ/nghiêng). Nhập tay.' + kem, "text-danger");
        }).catch(function () {
            tt('<i class="fas fa-triangle-exclamation"></i> Không tải được bộ nhận dạng (mạng chặn CDN). Nhập tay.' + (dinhKem ? " Bản scan vẫn được đính kèm." : ""), "text-danger");
        });
    }

    w.SBPhieuChiOcr = { quet: quet };
})(window, document);


/* ---- Hợp đồng (Dự án › Quản lý hợp đồng, moForm) — window.SBHopDongOcr ----
   Điền #hdF_* + đính kèm sau khi lưu qua SBKT KT_DINHKEM (RefType 'HDDA', cầu nối /QuanLyDuAn/HdDinhKem/). */
(function (w, d) {
    "use strict";
    if (w.SBHopDongOcr) return;
    var anh = null;              // {ten, loai, b64} bản scan vừa quét (đính kèm sau khi lưu)
    var DK_DUONG = "/QuanLyDuAn/HdDinhKem/";

    function tt($w, msg, mau) {
        var e = $w && $w.find ? $w.find(".hdocr-tt")[0] : null; if (!e) return;
        e.className = "hdocr-tt small " + (mau || "text-muted"); e.innerHTML = msg || "";
    }
    function soVN(s) { return w.SBOcr ? w.SBOcr.soVN(s) : 0; }

    // ---- phân tích hợp đồng ----
    function phanTich(text) {
        var t = (text || "").replace(/\r/g, " "), ra = {}, m;
        // Số hợp đồng: "Số: 12/2026/HĐKT", "Hợp đồng số 12/2026/HĐ-ABC"
        m = t.match(/(?:h[ợo]p\s*đ[ồo]ng\s*)?s[ốôọo]\s*[:\.]?\s*([0-9][0-9A-Za-zĐđ\/\.\-_]{2,30})/i);
        if (m) ra.soHopDong = m[1].replace(/[.\s]+$/, "");
        // Ngày ký: "ngày 05 tháng 12 năm 2026" hoặc dd/mm/yyyy
        m = t.match(/ng[àa]y\s*(\d{1,2})\s*th[áa]ng\s*(\d{1,2})\s*n[ăa]m\s*(\d{4})/i);
        if (m) ra.ngayKy = m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2);
        else { m = t.match(/(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})/); if (m) ra.ngayKy = m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2); }
        // Tên hợp đồng: "V/v ..." hoặc dòng sau "HỢP ĐỒNG"
        m = t.match(/v\/v\s*[:\.]?\s*([^\n]{5,120})/i);
        if (m) ra.tenHopDong = m[1].replace(/\s+/g, " ").trim();
        else { m = t.match(/h[ợo]p\s*đ[ồo]ng\s+([^\n0-9][^\n]{4,110})/i); if (m) ra.tenHopDong = m[1].replace(/\s+/g, " ").trim(); }
        // Nhà thầu / Bên B / Bên bán / Bên cho thuê — tên công ty
        m = t.match(/(?:b[êe]n\s*b|nh[àa]\s*th[âầ]u|b[êe]n\s*b[áa]n|b[êe]n\s*cung\s*c[âấ]p|đ[ơo]n\s*v[ịi]\s*nh[âậ]n)\b[^\n:]*[:\.]?\s*((?:c[ôo]ng\s*ty\s*)?[^\n]{3,90})/i);
        if (m) ra.nhaThau = m[1].replace(/\s+/g, " ").trim();
        // Giá trị hợp đồng: "Giá trị hợp đồng: 1.200.000.000 đồng", "Tổng giá trị", "thành tiền"
        m = t.match(/(?:gi[áa]\s*tr[ịi]\s*(?:h[ợo]p\s*đ[ồo]ng|t[ạa]m\s*t[íi]nh)?|t[ổo]ng\s*gi[áa]\s*tr[ịi]|t[ổo]ng\s*c[ộo]ng|th[àa]nh\s*ti[êề]n)\s*(?:h[ợo]p\s*đ[ồo]ng)?\s*[:\.]?\s*([0-9][0-9.,\s]{5,})\s*(?:đ|vn[đd]|đ[ồo]ng)/i);
        if (m) ra.giaTri = soVN(m[1]);
        return ra;
    }

    function dien($w, ra) {
        var da = [];
        function inp(k, v) { var e = $w.find("#hdF_" + k); if (e.length && v != null && v !== "") { e.val(v); return true; } return false; }
        function num(k, v) { var e = $w.find("#hdF_" + k), n = e.data && e.data("kendoNumericTextBox"); if (n && v) { n.value(Number(v)); return true; } return false; }
        if (ra.soHopDong && inp("SoHopDong", ra.soHopDong)) da.push("Số HĐ");
        if (ra.tenHopDong && inp("TenHopDong", ra.tenHopDong)) da.push("Tên HĐ");
        if (ra.nhaThau && inp("NhaThau", ra.nhaThau)) da.push("Nhà thầu");
        if (ra.giaTri && num("GiaTriHopDong", ra.giaTri)) da.push("Giá trị");
        if (ra.ngayKy && inp("NgayKy", ra.ngayKy)) da.push("Ngày ký");
        return da;
    }

    function quet(file, $w) {
        if (!file || !$w || !w.SBOcr) return;
        w.SBOcr.docFile(file).then(function (a) { anh = a; });
        tt($w, '<i class="fas fa-spinner fa-spin"></i> Đang tải bộ nhận dạng…');
        w.SBOcr.ocr(file, function (p) { tt($w, '<i class="fas fa-spinner fa-spin"></i> Đang quét hợp đồng… ' + p + "%"); }).then(function (text) {
            var da = dien($w, phanTich(text));
            if (da.length) tt($w, '<i class="fas fa-circle-check"></i> Đã điền: ' + da.join(", ") + ". Kiểm lại rồi Lưu — bản scan tự đính kèm.", "text-success");
            else tt($w, '<i class="fas fa-triangle-exclamation"></i> Không đọc được trường nào (ảnh mờ/nghiêng). Nhập tay; bản scan vẫn tự đính kèm khi lưu.', "text-danger");
        }).catch(function () { tt($w, '<i class="fas fa-triangle-exclamation"></i> Không tải được bộ nhận dạng (mạng chặn CDN). Nhập tay.', "text-danger"); });
    }

    function dinhKemAnh(refId) {
        if (!anh || !refId || !w.SBKT) return;
        var a = anh;
        w.SBKT.api("dinh-kem-luu", { RefType: "HDDA", RefId: refId, TenFile: a.ten, LoaiFile: a.loai, NoiDungBase64: a.b64 }, DK_DUONG)
            .then(function () { if (w.toastr) toastr.success("Đã đính kèm bản scan hợp đồng."); })
            .catch(function () { });
    }

    w.SBHopDongOcr = {
        quet: quet,
        coAnh: function () { return !!anh; },
        // gọi sau khi lưu hợp đồng thành công: đính kèm bản scan vào HĐ (mới/sửa)
        sauLuu: function (data) {
            try {
                var id = data && (data.Id || data.id);
                if (id && anh) { dinhKemAnh(id); anh = null; }
            } catch (e) { }
        },
        xoa: function () { anh = null; }
    };
})(window, document);


/* ---- Đề xuất mua hàng (Tài chính › cửa sổ mhMo) — window.SBDxmhOcr ----
   Điền [data-h] + thêm dòng .mh-dong; đính kèm sau khi lưu qua SBKT KT_DINHKEM (RefType 'DXMH', cầu nối mặc định /KeToan/KtTienIch/). */
(function (w, d) {
    "use strict";
    if (w.SBDxmhOcr) return;
    var anh = null;              // {ten, loai, b64} bản scan vừa quét (đính kèm sau khi lưu)
    var REF = "DXMH";

    function tt($w, msg, mau) {
        var e = $w && $w.find ? $w.find(".mh-ocr-tt")[0] : null; if (!e) return;
        e.className = "mh-ocr-tt small " + (mau || "text-muted"); e.innerHTML = msg || "";
    }
    function soVN(s) { return w.SBOcr ? w.SBOcr.soVN(s) : 0; }
    function iso(dt) { if (!dt || isNaN(dt)) return ""; return dt.getFullYear() + "-" + ("0" + (dt.getMonth() + 1)).slice(-2) + "-" + ("0" + dt.getDate()).slice(-2); }

    function phanTich(text) {
        var t = (text || "").replace(/\r/g, " "), ra = {}, m;
        // Ngày
        m = t.match(/ng[àa]y\s*(\d{1,2})\s*th[áa]ng\s*(\d{1,2})\s*n[ăa]m\s*(\d{4})/i);
        if (m) ra.ngay = new Date(+m[3], +m[2] - 1, +m[1]);
        else { m = t.match(/(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})/); if (m) ra.ngay = new Date(+m[3], +m[2] - 1, +m[1]); }
        // Tiêu đề: "V/v ..." hoặc dòng sau "BÁO GIÁ"
        m = t.match(/v\/v\s*[:\.]?\s*([^\n]{5,120})/i);
        if (m) ra.tieuDe = m[1].replace(/\s+/g, " ").trim();
        else { m = t.match(/b[áa]o\s*gi[áa]\s+([^\n0-9][^\n]{4,110})/i); if (m) ra.tieuDe = m[1].replace(/\s+/g, " ").trim(); }
        // Nhà cung cấp / đơn vị bán (ghi vào tên hàng/tiêu đề phụ)
        m = t.match(/(?:đ[ơo]n\s*v[ịi]\s*b[áa]n(?:\s*h[àa]ng)?|ng[ưu][ờo]i\s*b[áa]n|nh[àa]\s*cung\s*c[âấ]p|c[ôo]ng\s*ty)\b[^\n:]*[:\.]?\s*((?:c[ôo]ng\s*ty\s*)?[^\n]{3,80})/i);
        if (m) ra.ncc = m[1].replace(/\s+/g, " ").trim();
        // Tiền hàng (trước thuế) / Tổng cộng (sau thuế)
        m = t.match(/(?:c[ộo]ng\s*ti[êề]n\s*h[àa]ng|ti[êề]n\s*h[àa]ng|đ[ơo]n\s*gi[áa])\s*[:\.]?\s*([0-9][0-9.,\s]{4,})/i);
        if (m) ra.tienHang = soVN(m[1]);
        m = t.match(/(?:t[ổo]ng\s*c[ộo]ng\s*ti[êề]n\s*thanh\s*to[áa]n|t[ổo]ng\s*ti[êề]n\s*thanh\s*to[áa]n|t[ổo]ng\s*thanh\s*to[áa]n|t[ổo]ng\s*c[ộo]ng|th[àa]nh\s*ti[êề]n)\s*[:\.]?\s*([0-9][0-9.,\s]{4,})/i);
        if (m) ra.tongCong = soVN(m[1]);
        // % VAT
        m = t.match(/(?:thu[êe]\s*su[âấ]t\s*)?(?:gtgt|vat)\s*[:\(]?\s*(\d{1,2})\s*%/i);
        if (m) ra.vat = +m[1]; else { m = t.match(/\(\s*(\d{1,2})\s*%\s*\)/); if (m) ra.vat = +m[1]; }
        return ra;
    }

    function setH($w, f, v) { var e = $w.find('[data-h="' + f + '"]'); if (e.length && v != null && v !== "" && !e.prop("disabled")) { e.val(v); return true; } return false; }

    // điền 1 dòng hàng: dùng dòng đầu nếu Tên hàng trống, không thì bấm "Thêm dòng"
    function themDong($w, ten, soLuong, donGia, vat) {
        var $tbody = $w.find(".mh-dong tbody"); if (!$tbody.length) return false;
        var $r = $tbody.find("tr").filter(function () { return !($(this).find('[data-f="TenHang"]').val() || "").trim(); }).first();
        if (!$r.length) { $w.find(".mh-them-dong").trigger("click"); $r = $tbody.find("tr:last"); }
        if (!$r.length) return false;
        var set = function (f, v) { var e = $r.find('[data-f="' + f + '"]'); if (e.length && !e.prop("readonly")) e.val(v); };
        set("TenHang", ten || "Theo báo giá đính kèm");
        set("SoLuong", soLuong || 1);
        if (donGia != null) set("DonGia", donGia);
        if (vat != null) set("ThueVAT", vat);
        $r.find("input").first().trigger("input");   // kích hoạt tính lại tổng (handler input.mh)
        return true;
    }

    function dien($w, ra) {
        var da = [];
        if (ra.tieuDe && setH($w, "TieuDe", ra.tieuDe)) da.push("Tiêu đề");
        if (ra.ngay && !isNaN(ra.ngay) && setH($w, "NgayDeXuat", iso(ra.ngay))) da.push("Ngày đề xuất");
        // số tiền → 1 dòng hàng
        var tienHang = ra.tienHang, vat = ra.vat;
        if (!tienHang && ra.tongCong) {
            if (ra.vat) tienHang = Math.round(ra.tongCong / (1 + ra.vat / 100));
            else { tienHang = ra.tongCong; vat = 0; }
        } else if (tienHang && ra.tongCong && ra.vat == null) {
            vat = tienHang > 0 ? Math.round((ra.tongCong / tienHang - 1) * 100) : 0;
        }
        if (tienHang != null && tienHang > 0) {
            var ten = ra.tieuDe || ra.ncc || "";
            if (themDong($w, ten, 1, tienHang, vat || 0)) da.push("Dòng hàng");
        }
        return da;
    }

    function quet(file, $w) {
        if (!file || !$w || !w.SBOcr) return;
        w.SBOcr.docFile(file).then(function (a) { anh = a; });
        tt($w, '<i class="fas fa-spinner fa-spin"></i> Đang tải bộ nhận dạng…');
        w.SBOcr.ocr(file, function (p) { tt($w, '<i class="fas fa-spinner fa-spin"></i> Đang quét báo giá… ' + p + "%"); }).then(function (text) {
            var da = dien($w, phanTich(text));
            if (da.length) tt($w, '<i class="fas fa-circle-check"></i> Đã điền: ' + da.join(", ") + ". Kiểm lại rồi Lưu — bản scan tự đính kèm.", "text-success");
            else tt($w, '<i class="fas fa-triangle-exclamation"></i> Không đọc được trường nào (ảnh mờ/nghiêng). Nhập tay; bản scan vẫn tự đính kèm khi lưu.', "text-danger");
        }).catch(function () { tt($w, '<i class="fas fa-triangle-exclamation"></i> Không tải được bộ nhận dạng (mạng chặn CDN). Nhập tay.', "text-danger"); });
    }

    function dinhKemAnh(refId) {
        if (!anh || !refId || !w.SBKT) return;
        var a = anh;
        w.SBKT.api("dinh-kem-luu", { RefType: REF, RefId: refId, TenFile: a.ten, LoaiFile: a.loai, NoiDungBase64: a.b64 })
            .then(function () { if (w.toastr) toastr.success("Đã đính kèm bản scan vào phiếu đề xuất."); })
            .catch(function () { });
    }

    w.SBDxmhOcr = {
        quet: quet,
        moMoi: function () { anh = null; },                 // gọi khi mở form
        // gọi sau khi lưu phiếu thành công (API trả {Id, SoDeXuat})
        sauLuu: function (data) {
            try { var id = data && (data.Id || data.id); if (id && anh) { dinhKemAnh(id); anh = null; } } catch (e) { }
        }
    };
})(window, document);


/* ---- Hóa đơn điện tử (#hdModal) — window.HddtOcr ----
   Điền #f* + đính kèm KT_DINHKEM qua fetch POST /KeToan/KtTienIch/dinh-kem-luu (RefType 'HOADON').
   Tự gắn: change #fOcrFile để quét; click #hdThem/#fLoai để reset. */
(function (w, d) {
    "use strict";
    if (w.HddtOcr) return;
    var anh = null;              // {ten, loai, b64} ảnh vừa quét (để đính kèm sau khi lưu)

    function $id(x) { return d.getElementById(x); }
    function tt(msg, mau) { var e = $id("fOcrTT"); if (!e) return; e.className = "small " + (mau || "text-muted"); e.innerHTML = msg || ""; }
    function soVN(s) { return w.SBOcr ? w.SBOcr.soVN(s) : 0; }

    // ---- phân tích hóa đơn GTGT Việt Nam ----
    function phanTich(text) {
        var t = (text || "").replace(/\r/g, " "), g = t.toLowerCase(), ra = {};
        var m;
        m = t.match(/k[ýy]\s*hi[ệe]u\s*[:\.]?\s*([0-9]?[A-Z0-9ĐĂÂÊÔƠƯ]{4,9})/i); if (m) ra.kyHieu = m[1].toUpperCase();
        m = t.match(/s[ốôọo]\s*(?:h[óo]a\s*đ[ơo]n|hđ|invoice|no)?\s*[:\.]?\s*0*([0-9]{1,10})(?!\s*%)/i); if (m) ra.so = m[1];
        m = t.match(/ng[àa]y\s*(\d{1,2})\s*th[áa]ng\s*(\d{1,2})\s*n[ăa]m\s*(\d{4})/i);
        if (m) ra.ngay = m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2);
        else { m = t.match(/(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})/); if (m) ra.ngay = m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2); }
        m = t.match(/(?:m[ãa]\s*s[ốô]\s*thu[êế]|mst|tax\s*code)\s*[:\.]?\s*([0-9]{10}(?:[-\s]?[0-9]{3})?)/i); if (m) ra.mst = m[1].replace(/\s/g, "");
        // tên đối tác: dòng sau "Đơn vị bán hàng" / "Người bán" / "Tên đơn vị"
        m = t.match(/(?:đơn\s*v[ịi]\s*b[áa]n\s*h[àa]ng|ng[ưu][ờo]i\s*b[áa]n|t[êe]n\s*đơn\s*v[ịi]|seller)\s*[:\.]?\s*([^\n]{3,80})/i);
        if (m) ra.doiTac = m[1].replace(/\s+/g, " ").trim();
        // thuế suất
        m = g.match(/thu[êế]\s*su[âấ]t\s*(?:gtgt)?\s*[:\.]?\s*(\d{1,2})\s*%/); if (m) ra.ts = m[1];
        // tiền trước thuế: "cộng tiền hàng" / "tiền chưa thuế" / "thành tiền chưa thuế"
        m = t.match(/(?:c[ộo]ng\s*ti[êề]n\s*h[àa]ng|ti[êề]n\s*ch[ưu]a\s*(?:thu[êế]|vat)|th[àa]nh\s*ti[êề]n\s*ch[ưu]a\s*thu[êế]|amount\s*before\s*vat)\s*[:\.]?\s*([0-9][0-9.,\s]{3,})/i);
        if (m) ra.truoc = soVN(m[1]);
        return ra;
    }

    function dien(ra) {
        var da = [];
        function set(id, v, ev) { var e = $id(id); if (e && v != null && v !== "") { e.value = v; if (ev) e.dispatchEvent(new Event(ev, { bubbles: true })); return true; } return false; }
        if (ra.kyHieu && set("fKyHieu", ra.kyHieu)) da.push("Ký hiệu");
        if (ra.so && set("fSo", ra.so)) da.push("Số HĐ");
        if (ra.ngay && set("fNgay", ra.ngay)) da.push("Ngày");
        if (ra.mst && set("fMST", ra.mst)) da.push("MST");
        if (ra.doiTac && set("fDoiTac", ra.doiTac)) da.push("Đối tác");
        if (ra.ts != null && $id("fTS")) { var o = $id("fTS").querySelector('option[value="' + ra.ts + '"]'); if (o) { $id("fTS").value = ra.ts; $id("fTS").dispatchEvent(new Event("change", { bubbles: true })); da.push("Thuế suất"); } }
        if (ra.truoc) { set("fTruoc", String(ra.truoc), "input"); $id("fTruoc") && $id("fTruoc").dispatchEvent(new Event("change", { bubbles: true })); da.push("Tiền trước thuế"); }
        return da;
    }

    function quet(file) {
        if (!file || !w.SBOcr) return;
        w.SBOcr.docFile(file).then(function (a) { anh = a; });
        tt('<i class="fas fa-spinner fa-spin"></i> Đang tải bộ nhận dạng…');
        w.SBOcr.ocr(file, function (p) { tt('<i class="fas fa-spinner fa-spin"></i> Đang quét hóa đơn… ' + p + "%"); }).then(function (text) {
            var da = dien(phanTich(text));
            if (da.length) tt('<i class="fas fa-circle-check"></i> Đã điền: ' + da.join(", ") + ". Kiểm lại rồi Lưu — ảnh tự đính kèm.", "text-success");
            else tt('<i class="fas fa-triangle-exclamation"></i> Không đọc được trường nào (ảnh mờ/nghiêng). Nhập tay; ảnh vẫn tự đính kèm khi lưu.', 'text-danger');
            // nếu đang sửa HĐ đã có Id → đính kèm ngay (chờ đọc base64 xong)
            var id = $id("fId") && $id("fId").value;
            if (id) w.SBOcr.docFile(file).then(function (a) { anh = a; dinhKemAnh(id); });
        }).catch(function () { tt('<i class="fas fa-triangle-exclamation"></i> Không tải được bộ nhận dạng (mạng chặn CDN). Nhập tay.', "text-danger"); });
    }

    function dinhKemAnh(refId) {
        if (!anh || !refId) return;
        var a = anh;
        fetch("/KeToan/KtTienIch/dinh-kem-luu", {
            method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ RefType: "HOADON", RefId: refId, TenFile: a.ten, LoaiFile: a.loai, NoiDungBase64: a.b64 })
        }).then(function () { if (w.toastr) toastr.success("Đã đính kèm ảnh hóa đơn đã quét."); }).catch(function () { });
    }

    // gọi từ handler Lưu (Index.cshtml): tự đính kèm ảnh vào HĐ vừa lưu
    w.HddtOcr = {
        sauLuu: function (res) {
            try {
                var id = res && res.Data && (res.Data.Id || res.Data.id || res.Data.HoaDonId);
                if (!id) id = $id("fId") && $id("fId").value;
                if (id && anh) { dinhKemAnh(id); anh = null; }
            } catch (e) { }
        }
    };

    d.addEventListener("change", function (e) {
        if (e.target && e.target.id === "fOcrFile" && e.target.files && e.target.files[0]) { quet(e.target.files[0]); e.target.value = ""; }
    });
    // mở form mới → xoá ảnh/trạng thái cũ
    d.addEventListener("click", function (e) {
        var t = e.target.closest ? e.target.closest("#hdThem, [data-hd-them], #fLoai") : null;
        if (t) { anh = null; tt(""); }
    });
})(window, document);

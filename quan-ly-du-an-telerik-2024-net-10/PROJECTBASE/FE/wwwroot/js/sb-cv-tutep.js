/* =====================================================================================================
   «TẠO CÔNG VIỆC TỪ TỆP» — 12/12/2026 (chủ dự án: «Làm mục 1: tạo công việc từ tệp»)
   Tải lên biên bản họp / kế hoạch / bảng phân công / bản ghi âm đã chuyển chữ (Word .docx · Excel .xlsx · .csv · PDF · .txt .md)
   hoặc dán nội dung → tách thành danh sách việc (tên · người · bắt đầu · hạn · kết quả cần đạt) → người giao duyệt / sửa / bỏ dòng
   → «Tạo N việc» giao hàng loạt qua ĐÚNG luồng «Giao việc mới» (/QuanLyCongViec/GiaoViecMoiLuu — kiểm thẩm quyền ở máy chủ, tự xác nhận,
   người được giao nhận thông báo), tuỳ chọn đính kèm tệp gốc vào từng việc.
   - Đọc chữ CHỈ trên trình duyệt (JSZip / pdf.js tự phục vụ ở /lib) — không gửi tệp đi đâu trước khi bấm «Tạo».
   - «Tách bằng trợ lý AI» (tuỳ chọn, chỉ khi bấm): gửi phần CHỮ lên /Home/TroLyTachViec → BE cauhinhhethong/trolyai-tachviec;
     không gửi danh sách nhân sự — tên người khớp trên máy. Chưa đặt khoá → dùng bộ tách tự động.
   Dùng:
     SBCvTuTep.mo({ duAnId, khiXong: function (kq) {} })
     Nút khai báo: <button data-sb-cv-tutep [data-du-an-id] hidden> — tự hiện khi có thẩm quyền giao việc (như «Giao việc mới»).
   Mục kế hoạch · khối lượng theo dòng (12/12): mỗi dòng chọn mục Dự trù công việc của dự án (lệnh «kh», như Giao việc mới) + khối lượng
     → gửi DmCongViecId / DonVi / KhoiLuong / GioMoiDonVi; tự khớp mục theo tên việc + cột «Khối lượng / Số lượng» của bảng;
     vượt phần còn được giao chỉ cảnh báo đỏ, không chặn (nhập việc không ràng buộc); bỏ trống mục = giao tự do.
   Tệp cũ + bản scan (12/12): .doc .rtf .odt / .xls .ods → máy chủ chuyển trong bộ nhớ (/Home/ChuyenTepCu, Aspose sẵn có) thành .docx / .xlsx rồi đọc như thường;
     PDF không có lớp chữ (bản scan) + ảnh (jpg/png/webp/heic…) → nhận dạng chữ trên trình duyệt bằng bộ OCR dùng chung sb-ocr.js (SBOcr.ocr, tiếng Việt + Anh),
     tối đa 15 trang, có tiến độ; kết quả OCR đánh dấu «nên kiểm lại». Tesseract tự phục vụ ở /lib/tesseract (không cần Internet).
   Tạo xong phát window «sb:giaoviec-moi» (detail = { SoViec, DuAnId, TuTep: true }) để các màn tự nạp lại.
   ===================================================================================================== */
(function () {
    "use strict";
    if (window.SBCvTuTep) return;
    var KL = "/QuanLyCongViec/KhoiLuong", LUU = "/QuanLyCongViec/GiaoViecMoiLuu", AI = "/Home/TroLyTachViec";
    var TOI_DA_TEP = 25 * 1048576, TOI_DA_VIEC = 200, TOI_DA_CHU_AI = 30000, _khoiTao = null, _dangMo = null;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loai) {
        if (!m) return;
        if (window.toastr) return toastr[loai || "success"](m);
        if (loai === "error" && typeof showErrorNotify === "function") return showErrorNotify(m);
        if (typeof showSuccessNotify === "function" && loai !== "error") return showSuccessNotify(m);
        alert(m);
    }
    function boDau(s) { return String(s == null ? "" : s).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase().replace(/\s+/g, " ").trim(); }
    function isoNgay(d) { var x = d instanceof Date ? d : new Date(d); if (isNaN(x)) return ""; return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); }
    function hopLeIso(s) { var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s || ""); if (!m) return ""; var d = new Date(+m[1], +m[2] - 1, +m[3]); return d.getMonth() === +m[2] - 1 && +m[1] > 2000 && +m[1] < 2100 ? s : ""; }
    function uuid() { try { if (window.crypto && crypto.randomUUID) return crypto.randomUUID(); } catch (e) { } return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); }); }
    function klGoi(lenh, duLieu) {
        return $.ajax({ url: KL, type: "POST", dataType: "json", global: false, data: { lenh: lenh, congViecId: "", duLieu: duLieu == null ? "" : JSON.stringify(duLieu) } })
            .then(function (r) { return r && r.IsSuccess ? (r.Data || []) : $.Deferred().reject((r && r.Message) || "Không tải được dữ liệu.").promise(); },
                  function (x) { return $.Deferred().reject(x && (x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Mất kết nối, hãy thử lại.").promise(); });
    }
    function bo(d, i) { return (d && Array.isArray(d[i])) ? d[i] : []; }
    function khoiTao() {
        if (!_khoiTao) _khoiTao = klGoi("gvm-khoitao").then(function (d) { var a = bo(d, 0)[0] || {}; return { coQuyen: !!a.CoQuyen, duAn: bo(d, 1) }; }).fail(function () { _khoiTao = null; });
        return _khoiTao;
    }

    /* =========================== ĐỌC CHỮ CỦA TỆP (trên trình duyệt) =========================== */
    // Kết quả: { khoi: [ {loai:"p", t, ds:bool} | {loai:"bang", hang:[[ô…]]} ] }
    function xml(s) { return new DOMParser().parseFromString(s, "application/xml"); }
    function con(el, ten) { return Array.prototype.filter.call(el.childNodes || [], function (n) { return n.nodeName === ten; }); }
    function chuDoanW(p) {   // chữ của một w:p (w:t, tab, xuống dòng)
        var s = "";
        (function di(n) {
            Array.prototype.forEach.call(n.childNodes || [], function (c) {
                var t = c.nodeName;
                if (t === "w:t") s += c.textContent; else if (t === "w:tab") s += " "; else if (t === "w:br" || t === "w:cr") s += "\n";
                else if (t !== "w:pPr" && t !== "w:rPr" && t !== "w:instrText" && t !== "w:delText") di(c);
            });
        })(p);
        return s;
    }
    function docDocx(buf) {
        return window.sbJSZip().then(function (JSZip) { return JSZip.loadAsync(buf); }).then(function (z) {
            var f = z.file("word/document.xml"); if (!f) throw new Error("Tệp Word không đúng định dạng .docx.");
            return f.async("string");
        }).then(function (s) {
            var d = xml(s), than = d.getElementsByTagName("w:body")[0], khoi = [];
            if (!than) throw new Error("Tệp Word không có nội dung.");
            (function duyet(n) {
                Array.prototype.forEach.call(n.childNodes || [], function (c) {
                    if (c.nodeName === "w:p") {
                        var pPr = con(c, "w:pPr")[0], ps = pPr && con(pPr, "w:pStyle")[0], ds = !!(pPr && (pPr.getElementsByTagName("w:numPr").length || (ps && /list/i.test(ps.getAttribute("w:val") || ""))));
                        chuDoanW(c).split("\n").forEach(function (t, i) { khoi.push({ loai: "p", t: t, ds: ds && i === 0 }); });
                    } else if (c.nodeName === "w:tbl") {
                        var hang = con(c, "w:tr").map(function (tr) { return con(tr, "w:tc").map(function (tc) { return con(tc, "w:p").map(chuDoanW).join(" ").replace(/\s+/g, " ").trim(); }); });
                        if (hang.length) khoi.push({ loai: "bang", hang: hang });
                    } else if (c.nodeType === 1) duyet(c);
                });
            })(than);
            return { khoi: khoi };
        });
    }
    function cotSo(ref) { var m = /^([A-Z]+)/.exec(ref || ""), n = 0; if (!m) return -1; for (var i = 0; i < m[1].length; i++) n = n * 26 + (m[1].charCodeAt(i) - 64); return n - 1; }
    function docXlsx(buf) {
        var z;
        return window.sbJSZip().then(function (JSZip) { return JSZip.loadAsync(buf); }).then(function (x) {
            z = x;
            var wb = z.file("xl/workbook.xml"), rel = z.file("xl/_rels/workbook.xml.rels"), ss = z.file("xl/sharedStrings.xml");
            if (!wb) throw new Error("Tệp Excel không đúng định dạng .xlsx.");
            return Promise.all([wb.async("string"), rel ? rel.async("string") : "", ss ? ss.async("string") : ""]);
        }).then(function (a) {
            var dRel = a[1] ? xml(a[1]) : null, dich = {};
            if (dRel) Array.prototype.forEach.call(dRel.getElementsByTagName("Relationship"), function (r) { dich[r.getAttribute("Id")] = r.getAttribute("Target"); });
            var chuoi = a[2] ? Array.prototype.map.call(xml(a[2]).getElementsByTagName("si"), function (si) { return Array.prototype.map.call(si.getElementsByTagName("t"), function (t) { return t.textContent; }).join(""); }) : [];
            var sheets = Array.prototype.map.call(xml(a[0]).getElementsByTagName("sheet"), function (s) {
                var t = dich[s.getAttribute("r:id")] || ""; t = t.replace(/^\/?xl\//, ""); return { ten: s.getAttribute("name"), an: s.getAttribute("state") === "hidden", duong: t ? "xl/" + t : "" };
            }).filter(function (s) { return s.duong && !s.an && z.file(s.duong); }).slice(0, 5);
            return Promise.all(sheets.map(function (s) {
                return z.file(s.duong).async("string").then(function (str) {
                    var hang = [];
                    Array.prototype.forEach.call(xml(str).getElementsByTagName("row"), function (r) {
                        var dong = [];
                        Array.prototype.forEach.call(r.getElementsByTagName("c"), function (c) {
                            var i = cotSo(c.getAttribute("r")), t = c.getAttribute("t"), v = c.getElementsByTagName("v")[0], val;
                            if (i < 0 || i > 60) return;
                            if (t === "s") val = chuoi[+(v ? v.textContent : -1)] || "";
                            else if (t === "inlineStr") val = Array.prototype.map.call(c.getElementsByTagName("t"), function (x) { return x.textContent; }).join("");
                            else val = v ? v.textContent : "";
                            dong[i] = { v: String(val == null ? "" : val).trim(), so: t !== "s" && t !== "inlineStr" && t !== "str" && v != null && /^-?\d+(\.\d+)?$/.test(v.textContent) };
                        });
                        for (var k = 0; k < dong.length; k++) if (!dong[k]) dong[k] = { v: "", so: false };
                        if (dong.some(function (o) { return o.v; })) hang.push(dong);
                    });
                    return { loai: "bang", hang: hang, ten: s.ten, xlsx: true };
                });
            }));
        }).then(function (bangs) { return { khoi: bangs.filter(function (b) { return b.hang.length; }) }; });
    }
    function docCsv(s) {
        var dauPhan = [",", ";", "\t"].map(function (c) { return { c: c, n: (s.slice(0, 4000).match(new RegExp(c === "\t" ? "\\t" : c, "g")) || []).length }; }).sort(function (a, b) { return b.n - a.n; })[0].c;
        var hang = [], dong = [], o = "", trongNhay = false;
        for (var i = 0; i < s.length; i++) {
            var ch = s[i];
            if (trongNhay) { if (ch === '"') { if (s[i + 1] === '"') { o += '"'; i++; } else trongNhay = false; } else o += ch; }
            else if (ch === '"') trongNhay = true;
            else if (ch === dauPhan) { dong.push(o.trim()); o = ""; }
            else if (ch === "\n" || ch === "\r") { if (ch === "\r" && s[i + 1] === "\n") i++; dong.push(o.trim()); o = ""; if (dong.some(Boolean)) hang.push(dong); dong = []; }
            else o += ch;
        }
        dong.push(o.trim()); if (dong.some(Boolean)) hang.push(dong);
        return { khoi: [{ loai: "bang", hang: hang }] };
    }
    var huaPdf = null;
    function napPdf() {
        if (window.pdfjsLib && window.pdfjsLib.getDocument) return Promise.resolve(window.pdfjsLib);
        var B = location.origin + "/lib/pdfjs/legacy/build/", V = "?v=3.11.174";
        if (!huaPdf) huaPdf = fetch(B + "pdf.min.js" + V).then(function (r) { if (!r.ok) throw new Error("Không nạp được bộ đọc PDF"); return r.text(); }).then(function (s) {
            new Function("define", "module", "exports", s)();
            var L = window.pdfjsLib; if (!L || !L.getDocument) throw new Error("Không nạp được bộ đọc PDF");
            L.GlobalWorkerOptions.workerSrc = B + "pdf.worker.min.js" + V; return L;
        }).catch(function (e) { huaPdf = null; throw e; });
        return huaPdf;
    }
    function docPdf(buf, tienDo) {
        var G = location.origin + "/lib/pdfjs/";
        return napPdf().then(function (L) {
            return L.getDocument({ data: new Uint8Array(buf), cMapUrl: G + "cmaps/", cMapPacked: true, standardFontDataUrl: G + "standard_fonts/", isEvalSupported: false }).promise;
        }).then(function (d) {
            var n = Math.min(d.numPages, 60), viec = [];
            for (var k = 1; k <= n; k++) viec.push(d.getPage(k).then(function (p) { return p.getTextContent(); }).then(function (tc) {
                var s = ""; tc.items.forEach(function (it) { s += it.str; if (it.hasEOL) s += "\n"; }); return s;
            }).catch(function () { return ""; }));
            return Promise.all(viec).then(function (ds) {
                var kq = docVanBan(ds.join("\n"));
                if (kq.khoi.some(function (k) { return k.t && k.t.trim().length > 2; })) { try { d.destroy(); } catch (e) { } return kq; }
                return ocrPdf(d, tienDo).then(function (x) { try { d.destroy(); } catch (e) { } return x; }, function (e) { try { d.destroy(); } catch (x) { } throw e; });   // bản scan → nhận dạng chữ
            });
        });
    }
    /* ---------- nhận dạng chữ (OCR) — bộ dùng chung sb-ocr.js (Tesseract, vie+eng), chỉ chạy trên trình duyệt ---------- */
    var TOI_DA_TRANG_OCR = 15, huaOcr = null;
    function napOcr() {
        if (window.SBOcr && SBOcr.ocr) return Promise.resolve(window.SBOcr);
        if (!huaOcr) huaOcr = new Promise(function (ok, loi) {
            var sc = document.createElement("script"); sc.src = "/js/sb-ocr.js?v=tess511";
            sc.onload = function () { window.SBOcr && SBOcr.ocr ? ok(window.SBOcr) : loi(new Error("Không nạp được bộ nhận dạng chữ.")); };
            sc.onerror = function () { huaOcr = null; loi(new Error("Không nạp được bộ nhận dạng chữ.")); };
            document.head.appendChild(sc);
        });
        return huaOcr;
    }
    function ocrAnh(nguon, tienDo, nhan) {   // nguon: File / Blob / data URL → chữ
        return napOcr().then(function (O) {
            return O.ocr(nguon, function (pt) { if (tienDo) tienDo(nhan + " " + pt + "%"); });
        }).catch(function (e) { throw new Error(e && e.message === "cdn" ? "Không tải được bộ nhận dạng chữ — hãy tải lại trang hoặc dán nội dung." : (e && e.message) || "Nhận dạng chữ không thành công."); });
    }
    function ocrPdf(d, tienDo) {
        var n = Math.min(d.numPages, TOI_DA_TRANG_OCR), chu = [], k = 0;
        function trang() {
            if (++k > n) return Promise.resolve();
            return d.getPage(k).then(function (p) {
                var vp = p.getViewport({ scale: 1 }), tl = Math.min(2.2, 2000 / Math.max(vp.width, vp.height) * 1.4);   // đủ nét cho OCR, không quá nặng
                vp = p.getViewport({ scale: Math.max(1, tl) });
                var cv = document.createElement("canvas"); cv.width = Math.round(vp.width); cv.height = Math.round(vp.height);
                return p.render({ canvasContext: cv.getContext("2d"), viewport: vp }).promise.then(function () {
                    var url = cv.toDataURL("image/png"); cv.width = cv.height = 0;
                    return ocrAnh(url, tienDo, "Nhận dạng chữ trang " + k + "/" + n + " (bản scan) —");
                });
            }).then(function (t) { chu.push(t || ""); return trang(); });
        }
        if (tienDo) tienDo("PDF là bản scan — đang nhận dạng chữ…");
        return trang().then(function () {
            var kq = docVanBan(chu.join("\n")); kq.ocr = true; kq.ghiChu = d.numPages > n ? "chỉ nhận dạng " + n + "/" + d.numPages + " trang đầu" : "";
            if (!kq.khoi.some(function (x) { return x.t && x.t.trim(); })) throw new Error("Không nhận dạng được chữ trong bản scan — ảnh mờ hoặc không có chữ; hãy dán nội dung.");
            return kq;
        });
    }
    function chuyenTepCu(f, tienDo) {   // .doc .rtf .odt .xls .ods → máy chủ chuyển trong bộ nhớ → ArrayBuffer .docx / .xlsx
        if (tienDo) tienDo("Đang chuyển tệp Office cũ…");
        var fd = new FormData(); fd.append("tep", f, f.name);
        return fetch("/Home/ChuyenTepCu", { method: "POST", body: fd, credentials: "same-origin" }).then(function (r) {
            if (r.status === 401) throw new Error("Phiên đăng nhập đã hết, vui lòng đăng nhập lại.");
            if (!r.ok) return r.text().then(function (t) { throw new Error(t && t.length < 200 && !/</.test(t) ? t : "Không chuyển được tệp cũ — hãy lưu lại thành .docx / .xlsx."); });
            return r.arrayBuffer();
        }, function () { throw new Error("Mất kết nối, hãy thử lại."); });
    }
    function boDauAspose(doc) {   // bỏ dòng / sheet ghi chú của bộ chuyển đổi (Aspose) nếu có
        var la = function (t) { return /evaluation (only|warning|copy)|created with aspose|aspose\.(words|cells)/i.test(t || ""); };
        doc.khoi = doc.khoi.filter(function (k) {
            if (k.loai === "bang") { if (la(k.ten)) return false; k.hang = k.hang.filter(function (h) { return !h.some(function (o) { return la(giaTri(o)); }); }); return k.hang.length > 0; }
            return !la(k.t);
        });
        return doc;
    }
    function docVanBan(s) { return { khoi: String(s || "").replace(/\r\n?/g, "\n").split("\n").map(function (t) { return { loai: "p", t: t, ds: false }; }) }; }
    function docTep(f, tienDo) {
        var ten = f.name || "", duoi = (/\.([a-z0-9]+)$/i.exec(ten) || [])[1] || "";
        duoi = duoi.toLowerCase();
        if (f.size > TOI_DA_TEP) return Promise.reject(new Error("Tệp lớn hơn 25 MB — hãy tách nhỏ hoặc dán phần nội dung cần giao việc."));
        var buf = function () { return f.arrayBuffer ? f.arrayBuffer() : new Promise(function (ok, loi) { var r = new FileReader(); r.onload = function () { ok(r.result); }; r.onerror = loi; r.readAsArrayBuffer(f); }); };
        var chu = function () { return f.text ? f.text() : new Promise(function (ok, loi) { var r = new FileReader(); r.onload = function () { ok(r.result); }; r.onerror = loi; r.readAsText(f, "utf-8"); }); };
        if (duoi === "docx" || duoi === "docm") return buf().then(docDocx);
        if (duoi === "xlsx" || duoi === "xlsm") return buf().then(docXlsx);
        if (duoi === "pdf") return buf().then(function (b) { return docPdf(b, tienDo); });
        if (/^(doc|rtf|odt)$/.test(duoi)) return chuyenTepCu(f, tienDo).then(docDocx).then(boDauAspose);
        if (/^(xls|ods)$/.test(duoi)) return chuyenTepCu(f, tienDo).then(docXlsx).then(boDauAspose);
        if (/^(jpe?g|jfif|png|webp|bmp|gif|heic|heif)$/.test(duoi) || /^image\//.test(f.type || ""))
            return ocrAnh(f, tienDo, "Đang nhận dạng chữ trong ảnh —").then(function (t) {
                var kq = docVanBan(t); kq.ocr = true;
                if (!kq.khoi.some(function (x) { return x.t && x.t.trim(); })) throw new Error("Không nhận dạng được chữ trong ảnh — hãy dán nội dung.");
                return kq;
            });
        if (duoi === "csv" || duoi === "tsv") return chu().then(docCsv);
        if (/^(txt|md|markdown|log|srt|vtt|text)$/.test(duoi) || /^text\//.test(f.type || "")) return chu().then(function (s) {
            if (duoi === "srt" || duoi === "vtt") s = s.split(/\n/).filter(function (l) { return !/^\s*\d+\s*$/.test(l) && !/-->/.test(l) && !/^WEBVTT/.test(l); }).join("\n");
            return docVanBan(s);
        });
        return Promise.reject(new Error("Chưa đọc được loại tệp «." + (duoi || "?") + "» — dùng Word, Excel, PDF, ảnh chụp, .txt hoặc dán nội dung."));
    }

    /* =========================== TÁCH VIỆC TỰ ĐỘNG (quy tắc) =========================== */
    var TU_TEN = /^(ten cong viec|cong viec|noi dung( cong viec)?|nhiem vu|viec can lam|hang muc|dau viec|ten viec|task|cong tac|noi dung thuc hien|viec)$/;
    var TU_TEN_LONG = /(cong viec|noi dung|nhiem vu|hang muc|dau viec|task)/;
    var TU_NGUOI = /(nguoi thuc hien|nguoi phu trach|phu trach|thuc hien|nguoi lam|nguoi duoc giao|giao cho|chu tri|ca nhan|nguoi|assignee|owner|pic)/;
    var TU_HAN = /(han|thoi han|han hoan thanh|ngay hoan thanh|den ngay|deadline|due|ket thuc|ngay xong)/;
    var TU_BD = /(bat dau|tu ngay|ngay bat dau|start)/;
    var TU_KQ = /(ket qua|yeu cau|san pham|muc tieu|ghi chu|tieu chi)/;
    var TU_KL = /^(khoi luong|so luong|kl|sl|qty|quantity)\b/;
    function docSo(v) {   // «1.250,5» / «1,250.5» / «12» → số (null nếu không phải số)
        var t = String(v == null ? "" : v).replace(/\s/g, ""); if (!t) return null;
        if (/^-?\d{1,3}(\.\d{3})+(,\d+)?$/.test(t)) t = t.replace(/\./g, "").replace(",", ".");
        else if (/^-?\d{1,3}(,\d{3})+(\.\d+)?$/.test(t)) t = t.replace(/,/g, "");
        else t = t.replace(",", ".");
        var n = Number(t); return /^-?\d*\.?\d+$/.test(t) && isFinite(n) ? n : null;
    }
    function khopMuc(ten, kh) {   // tên việc ↔ mục kế hoạch (không dấu): tên mục nằm trong tên việc hoặc ngược lại; nhiều mục → lấy tên mục dài nhất, hoà thì bỏ
        var sach = function (x) { return boDau(x).replace(/[^a-z0-9 ]/g, " ").replace(/\s+/g, " ").trim(); };
        var t = sach(ten), tot = null, dai = 0, hoa = false; if (!t) return null;
        (kh || []).forEach(function (m) {
            var g = sach(m.TenGoi); if (g.length < 4) return;
            if ((" " + t + " ").indexOf(" " + g + " ") >= 0 || (t.length >= 6 && (" " + g + " ").indexOf(" " + t + " ") >= 0)) {
                if (g.length > dai) { tot = m; dai = g.length; hoa = false; } else if (g.length === dai) hoa = true;
            }
        });
        return hoa ? null : tot;
    }
    var BO_DONG = /^(bien ban|thanh phan|thoi gian|dia diem|chu tri|thu ky|kinh gui|noi nhan|can cu|ket luan|nguoi lap|xac nhan|ky ten|trang \d|page \d|cong hoa|doc lap|so:|v\/v)/;
    var DAU_DONG = /^\s*(?:[-–—•·*+▪►▶✓✔☐□◦○●]|\[\s?[xX ]?\s?\]|\(?\d{1,3}(?:\.\d{1,3})*[.)]|\(?[a-zA-Zđ][.)]|[IVXLC]{1,5}[.)])\s+/;

    function giaTri(o) { return o == null ? "" : (typeof o === "object" ? o.v : String(o)); }
    function ngayTuO(o) {   // ô bảng → yyyy-MM-dd
        if (o && typeof o === "object" && o.so) { var n = +o.v; if (n > 20000 && n < 80000) return isoNgay(new Date(Math.round((n - 25569) * 86400000) + new Date().getTimezoneOffset() * 60000)); }
        return ngayTuChu(giaTri(o), true);
    }
    function ngayTuChu(s, chiMot) {   // «25/12», «25-12-2026», «2026-12-25» → yyyy-MM-dd (chiMot: lấy ngày CUỐI trong chuỗi)
        s = String(s || ""); var ds = [], m, re = /(\d{4})-(\d{1,2})-(\d{1,2})|(\d{1,2})[\/.\-](\d{1,2})(?:[\/.\-](\d{2,4}))?/g, nam = new Date().getFullYear();
        while ((m = re.exec(s))) {
            var y, mo, d;
            if (m[1]) { y = +m[1]; mo = +m[2]; d = +m[3]; } else { d = +m[4]; mo = +m[5]; y = m[6] ? (+m[6] < 100 ? 2000 + +m[6] : +m[6]) : nam; }
            if (mo < 1 || mo > 12 || d < 1 || d > 31) continue;
            var iso = hopLeIso(y + "-" + ("0" + mo).slice(-2) + "-" + ("0" + d).slice(-2)); if (iso) ds.push({ iso: iso, i: m.index, dai: m[0].length });
        }
        return chiMot ? (ds.length ? ds[ds.length - 1].iso : "") : ds;
    }
    function tachDong(t) {   // một dòng chữ → { ten, nguoiChu, batDau, han }
        var s = String(t).normalize("NFC").replace(DAU_DONG, "").replace(/\s+/g, " ").trim(), nguoi = "", han = "", bd = "";
        var kd = function () { return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D"); };   // cùng độ dài với s (NFC) → dùng chỉ số cắt s; từ khoá không phân biệt dấu
        // «Phụ trách: X» / «Người thực hiện: X» / «giao X» / «(X)» cuối dòng
        var mN = /(?:^|[\s(,;–—-])(?:nguoi thuc hien|nguoi phu trach|phu trach|thuc hien|giao cho|chu tri|PT|NTH)\s*[:：\-–]\s*([^,;()\n–—]{2,60}?)(?=\s+[-–—]\s|\s*[,;()]|\s*$)/i.exec(kd());
        if (mN) { var dau = mN.index + mN[0].length - mN[1].length; nguoi = s.slice(dau, mN.index + mN[0].length).trim(); s = (s.slice(0, mN.index) + " " + s.slice(mN.index + mN[0].length).replace(/^\s*\)/, mN[0].charAt(0) === "(" ? "" : ")")).replace(/\s+/g, " ").trim(); }
        var mA = !nguoi && /@([A-Za-z0-9_.\-]{2,40})/.exec(s); if (mA) { nguoi = mA[1]; s = s.replace(mA[0], "").trim(); }
        // «… – Nguyễn Văn A» cuối dòng sau gạch ngang (tên 2–5 chữ viết hoa đầu) — tách trước phần ngày
        if (!nguoi) { var mC = /\s[–—-]\s*([A-ZÀ-Ỹ][\p{L}]*(?:\s+[A-ZÀ-Ỹ][\p{L}]*){1,4})\s*$/u.exec(s); if (mC) { nguoi = mC[1]; s = s.slice(0, mC.index).trim(); } }
        // «hạn: 25/12», «trước 25/12», «deadline 25/12», «từ 20/12 đến 25/12»
        var ds = ngayTuChu(s, false);
        if (ds.length) {
            han = ds[ds.length - 1].iso; if (ds.length > 1) bd = ds[0].iso;
            var mH = /[\s(,;–—-]*(?:thoi han|han hoan thanh|han|deadline|truoc ngay|truoc|xong truoc|hoan thanh truoc|den ngay|tu ngay|tu|den|ngay)?\s*[:：]?\s*(\d{4}-\d{1,2}-\d{1,2}|\d{1,2}[\/.\-]\d{1,2}(?:[\/.\-]\d{2,4})?)(?:\s*(?:-|–|den)\s*(\d{4}-\d{1,2}-\d{1,2}|\d{1,2}[\/.\-]\d{1,2}(?:[\/.\-]\d{2,4})?))?\s*\)?\s*$/i.exec(kd());
            if (mH && mH.index > 3) s = s.slice(0, mH.index).trim();
        }
        s = s.replace(/[\s,;:–—-]+$/, "").replace(/^\s*[:–—-]\s*/, "");
        return { ten: s, nguoiChu: nguoi, batDau: bd, han: han };
    }
    function timCot(dauBang, re, tranh) { for (var i = 0; i < dauBang.length; i++) { var h = boDau(dauBang[i]); if (h && re.test(h) && tranh.indexOf(i) < 0) return i; } return -1; }
    function tachBang(b) {
        var hang = b.hang, idx = -1, cot = null;
        for (var r = 0; r < Math.min(hang.length, 8) && idx < 0; r++) {
            var dau = hang[r].map(giaTri), ten = -1;
            for (var i = 0; i < dau.length; i++) { var h = boDau(dau[i]); if (h && h.length <= 40 && (TU_TEN.test(h) || TU_TEN_LONG.test(h))) { ten = i; break; } }
            if (ten < 0) continue;
            var dung = [ten], nguoi = timCot(dau, TU_NGUOI, dung); if (nguoi >= 0) dung.push(nguoi);
            var han = timCot(dau, TU_HAN, dung); if (han >= 0) dung.push(han);
            var bd = timCot(dau, TU_BD, dung); if (bd >= 0) dung.push(bd);
            var kq = timCot(dau, TU_KQ, dung); if (kq >= 0) dung.push(kq);
            var kl = timCot(dau, TU_KL, dung);
            idx = r; cot = { ten: ten, nguoi: nguoi, han: han, bd: bd, kq: kq, kl: kl };
        }
        if (idx < 0) return null;
        var ds = [];
        hang.slice(idx + 1).forEach(function (h) {
            var t = giaTri(h[cot.ten]).replace(/\s+/g, " ").trim();
            if (!t || t.length < 3 || /^\d+([.,]\d+)?$/.test(t) || /^(tong|cong|tong cong)\b/.test(boDau(t))) return;
            var x = tachDong(t);
            ds.push({
                ten: x.ten || t,
                nguoiChu: cot.nguoi >= 0 ? giaTri(h[cot.nguoi]).trim() : x.nguoiChu,
                han: (cot.han >= 0 ? ngayTuO(h[cot.han]) : "") || x.han,
                batDau: (cot.bd >= 0 ? ngayTuO(h[cot.bd]) : "") || x.batDau,
                ketQua: cot.kq >= 0 ? giaTri(h[cot.kq]).trim() : "",
                sl: cot.kl >= 0 ? docSo(giaTri(h[cot.kl])) : null
            });
        });
        return ds;
    }
    function tachCucBo(doc) {
        var viec = [], dong = [];
        doc.khoi.forEach(function (k) {
            if (k.loai === "bang") { var v = tachBang(k); if (v) viec = viec.concat(v); else k.hang.forEach(function (h) { var t = h.map(giaTri).filter(Boolean).join(" – "); if (t) dong.push({ t: t, ds: false }); }); }
            else if (k.t && k.t.trim()) dong.push(k);
        });
        if (!viec.length) {
            var coDau = dong.filter(function (d) { return d.ds || DAU_DONG.test(d.t); });
            var chon = coDau.length >= 2 ? coDau : dong.filter(function (d) { var t = d.t.trim(), b = boDau(t); return t.length >= 6 && t.length <= 300 && !/:\s*$/.test(t) && !BO_DONG.test(b) && /\p{L}/u.test(t); });
            chon.forEach(function (d) { var x = tachDong(d.t); if (x.ten && x.ten.length >= 3 && !/:\s*$/.test(x.ten)) viec.push({ ten: x.ten, nguoiChu: x.nguoiChu, han: x.han, batDau: x.batDau, ketQua: "" }); });
        }
        return viec.slice(0, TOI_DA_VIEC);
    }
    function chuCuaDoc(doc) {   // toàn bộ chữ (cho trợ lý AI) — bảng thành dòng «ô | ô»
        return doc.khoi.map(function (k) { return k.loai === "bang" ? k.hang.map(function (h) { return h.map(function (o) { var v = giaTri(o); return o && o.so && +v > 20000 && +v < 80000 ? ngayTuO(o) : v; }).join(" | "); }).join("\n") : (k.ds ? "- " : "") + k.t; }).join("\n").replace(/\n{3,}/g, "\n\n").trim();
    }

    /* =========================== KHỚP TÊN NGƯỜI (trên máy) =========================== */
    function khopNguoi(chuoi, ns, caDong) {
        var s = " " + boDau(chuoi).replace(/[^a-z0-9@._ ]/g, " ").replace(/\s+/g, " ") + " ";
        if (!s.trim() || !ns.length) return null;
        var tot = null, diem = 0;
        ns.forEach(function (n) {
            var ten = boDau(n.Ten || ""), un = boDau(n.UserName || ""), d = 0;
            if (ten && (s.trim() === ten)) d = 5;
            else if (un && (s.trim() === un || s.indexOf("@" + un + " ") >= 0)) d = 5;
            else if (ten && ten.indexOf(" ") > 0 && s.indexOf(" " + ten + " ") >= 0) d = 4 + ten.length / 1000;
            else if (!caDong && un && un.length >= 3 && s.indexOf(" " + un + " ") >= 0) d = 3;
            if (d > diem) { diem = d; tot = n; }
        });
        if (tot || caDong) return tot;
        // chỉ ghi tên gọi / 2 chữ cuối («Hùng», «Văn Hùng») → khớp khi DUY NHẤT
        var w = s.trim().split(" "), duoi2 = w.slice(-2).join(" "), duoi1 = w[w.length - 1];
        var c2 = w.length >= 2 ? ns.filter(function (n) { var t = boDau(n.Ten || ""); return t === duoi2 || (t.length > duoi2.length && t.slice(-duoi2.length - 1) === " " + duoi2); }) : [];
        if (c2.length === 1) return c2[0];
        if (w.length <= 2) { var c1 = ns.filter(function (n) { var t = boDau(n.Ten || "").split(" "); return t[t.length - 1] === duoi1; }); if (c1.length === 1) return c1[0]; }
        return null;
    }

    /* =========================== CSS =========================== */
    function css() {
        if (document.getElementById("sbCvtCss")) return;
        var P = "var(--primary-color,#2563eb)", B = "var(--border-color,#dfe5ee)", W = "var(--bg-card,var(--color-white,#fff))", T = "var(--text-color,#334155)", M = "var(--text-muted,#64748b)", S = "var(--primary-color-light,rgba(37,99,235,.08))";
        var s = document.createElement("style"); s.id = "sbCvtCss";
        s.textContent =
            "body.sb-cvt-tren .k-animation-container{z-index:2147483002!important}" +
            ".sb-cvt [hidden]{display:none!important}.sb-cvt,.sb-cvt *{box-sizing:border-box}" +
            ".sb-cvt-nen{position:fixed;inset:0;z-index:20040;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".sb-cvt{background:var(--bg-body,#f5f7fb);color:" + T + ";width:min(1320px,100%);height:min(860px,calc(100vh - 32px));display:flex;flex-direction:column;border-radius:var(--sb-bo-khung,10px);box-shadow:0 18px 48px rgba(15,23,42,.28);overflow:hidden}" +
            ".sb-cvt-dau{display:flex;align-items:center;gap:12px;padding:12px 16px;background:" + W + ";border-bottom:1px solid " + B + "}" +
            ".sb-cvt-dau .ic{width:44px;height:44px;border-radius:10px;background:" + S + ";color:" + P + ";display:flex;align-items:center;justify-content:center;font-size:20px;flex:0 0 auto}" +
            ".sb-cvt-dau .tt{flex:1 1 auto;min-width:0}.sb-cvt-dau h4{margin:0;font-size:19px;font-weight:700;color:" + T + "}.sb-cvt-dau .ph{font-size:13px;color:" + M + "}" +
            ".sb-cvt-x{width:41px;height:41px;border:0;background:transparent;font-size:26px;line-height:1;color:" + M + ";border-radius:8px;flex:0 0 auto}.sb-cvt-x:hover{background:" + S + ";color:" + T + "}" +
            ".sb-cvt-than{flex:1 1 auto;min-height:0;display:flex;flex-direction:column;gap:10px;padding:12px 16px;overflow:hidden}" +
            ".sb-cvt-the{background:" + W + ";border:1px solid " + B + ";border-radius:var(--sb-bo-khung,10px);padding:10px 12px}" +
            ".sb-cvt-l1{display:grid;grid-template-columns:minmax(220px,1fr) minmax(260px,1.4fr);gap:10px;align-items:end}" +
            ".sb-cvt label.n{display:block;font-size:13px;font-weight:600;color:" + M + ";margin:0 0 4px}" +
            ".sb-cvt select,.sb-cvt input[type=text],.sb-cvt input[type=date],.sb-cvt textarea{width:100%;min-height:41px;border:1px solid " + B + ";border-radius:var(--sb-bo-o,8px);padding:6px 10px;background:" + W + ";color:" + T + ";font-size:14px}" +
            ".sb-cvt textarea{min-height:90px;resize:vertical}" +
            ".sb-cvt button.nut{min-height:41px;min-width:max-content;border:1px solid " + B + ";background:" + W + ";color:" + P + ";border-radius:var(--sb-bo-o,8px);padding:0 14px;font-weight:600;display:inline-flex;align-items:center;gap:6px;white-space:nowrap}" +
            ".sb-cvt button.nut:hover:not(:disabled){background:" + S + "}.sb-cvt button.nut:disabled{opacity:.5;cursor:not-allowed}" +
            ".sb-cvt button.chinh{background:" + P + ";border-color:" + P + ";color:#fff}.sb-cvt button.chinh:hover:not(:disabled){filter:brightness(1.07);background:" + P + "}" +
            ".sb-cvt-tha{display:flex;align-items:center;gap:10px;min-height:41px;border:1.5px dashed " + B + ";border-radius:var(--sb-bo-o,8px);padding:4px 6px 4px 12px;color:" + M + ";font-size:13px}" +
            ".sb-cvt-tha.is-keo{border-color:" + P + ";background:" + S + "}.sb-cvt-tha .ten{flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:" + T + ";font-weight:600}" +
            ".sb-cvt-dan summary{cursor:pointer;color:" + P + ";font-weight:600;font-size:13px;padding:6px 0;list-style:none}.sb-cvt-dan summary::-webkit-details-marker{display:none}" +
            ".sb-cvt-dan .h{display:flex;gap:8px;align-items:flex-start;margin-top:6px}.sb-cvt-dan textarea{flex:1 1 auto}" +
            ".sb-cvt-cong{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.sb-cvt-cong .tt{flex:1 1 260px;font-size:13px;color:" + M + "}.sb-cvt-cong .tt b{color:" + T + "}" +
            ".sb-cvt-ap{display:flex;flex-wrap:wrap;gap:8px;align-items:center;font-size:13px;color:" + M + "}.sb-cvt-ap select{width:auto;min-width:200px;flex:1 1 200px}.sb-cvt-ap input[type=date]{width:auto;flex:0 1 160px}" +
            ".sb-cvt-ap label.ck{display:inline-flex;align-items:center;gap:6px;min-height:41px;margin:0;color:" + T + "}" +
            ".sb-cvt-bang{flex:1 1 auto;min-height:413px;overflow:auto;background:" + W + ";border:1px solid " + B + ";border-radius:var(--sb-bo-khung,10px)}" +
            ".sb-cvt-bang table{width:100%;border-collapse:separate;border-spacing:0;min-width:1300px}" +
            ".sb-cvt-bang th{position:sticky;top:0;z-index:1;background:var(--bg-light,#f1f5f9);font-size:12.5px;font-weight:700;color:" + M + ";text-align:left;padding:8px 6px;border-bottom:1px solid " + B + ";white-space:nowrap}" +
            ".sb-cvt-bang td{padding:5px 6px;border-bottom:1px solid " + B + ";vertical-align:top}" +
            ".sb-cvt-bang td input,.sb-cvt-bang td select{min-height:38px;font-size:13.5px}" +
            ".sb-cvt-bang tr.is-bo td{opacity:.45}.sb-cvt-bang tr.is-xong td{background:rgba(22,163,74,.06)}.sb-cvt-bang tr.is-loi td{background:rgba(220,38,38,.05)}" +
            ".sb-cvt-bang .so{width:34px;text-align:center;color:" + M + ";font-size:12px;padding-top:14px}.sb-cvt-bang .ck{width:36px;text-align:center;padding-top:12px}.sb-cvt-bang .ck input{width:18px;height:18px}" +
            ".sb-cvt-bang .goi{font-size:12px;color:" + M + ";margin-top:2px}.sb-cvt-bang .goi.do{color:var(--danger,#dc2626)}" +
            ".sb-cvt-bang select.thieu,.sb-cvt-bang input.thieu{border-color:var(--danger,#dc2626)}" +
            ".sb-cvt-bang td.c-bd,.sb-cvt-bang td.c-han{min-width:150px}.sb-cvt-bang td.c-kh{min-width:250px}.sb-cvt-bang td.c-kh select{width:100%}" +
            ".sb-cvt-bang .kl{display:flex;align-items:center;gap:6px;margin-top:4px}.sb-cvt-bang .kl input{flex:1 1 auto;min-width:0}.sb-cvt-bang .kl .dv{flex:0 0 auto;font-size:12.5px;color:" + M + ";max-width:90px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
            ".sb-cvt-bang .tt{font-size:12.5px;padding-top:12px;min-width:110px}.sb-cvt-bang .tt .ok{color:var(--success,#16a34a);font-weight:600}.sb-cvt-bang .tt .loi{color:var(--danger,#dc2626)}" +
            ".sb-cvt-bang .xoa{width:38px;height:38px;border:0;background:transparent;color:" + M + ";border-radius:8px}.sb-cvt-bang .xoa:hover{background:" + S + ";color:var(--danger,#dc2626)}" +
            ".sb-cvt-trong{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;min-height:380px;color:" + M + ";text-align:center;padding:20px}.sb-cvt-trong i{font-size:34px;opacity:.5}" +
            ".sb-cvt-them{margin:8px}" +
            ".sb-cvt-chan{display:flex;gap:8px;justify-content:flex-end;align-items:center;padding:10px 16px;background:" + W + ";border-top:1px solid " + B + "}.sb-cvt-chan .tt{flex:1 1 auto;font-size:13px;color:" + M + "}" +
            "@media (max-width:767.98px){.sb-cvt-nen{padding:0}.sb-cvt{width:100%;height:100%;max-height:none;border-radius:0}.sb-cvt-than{padding:10px;overflow:auto}" +
            ".sb-cvt-l1{grid-template-columns:1fr}.sb-cvt-bang{min-height:0;overflow:visible;border:0;background:transparent}.sb-cvt-bang table,.sb-cvt-bang tbody{display:block;min-width:0;width:100%}" +
            ".sb-cvt-dau .ph{display:none}.sb-cvt-ap{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr)}.sb-cvt-ap>span,.sb-cvt-ap select,.sb-cvt-ap label.ck{grid-column:1/-1}.sb-cvt-ap input[type=date],.sb-cvt-ap .k-datepicker{width:100%!important;min-width:0}.sb-cvt-ap button.nut{grid-column:1/-1;justify-content:center}" +
            ".sb-cvt-cong .tt{flex-basis:100%}.sb-cvt-cong button.nut{flex:1 1 0;justify-content:center}.sb-cvt-bang tr>*{min-width:0}" +
            ".sb-cvt-bang thead{display:none}.sb-cvt-bang tr{display:grid;grid-template-columns:36px minmax(0,1fr) minmax(0,1fr);gap:6px;background:" + W + ";border:1px solid " + B + ";border-radius:var(--sb-bo-khung,10px);padding:8px;margin-bottom:8px}" +
            ".sb-cvt-bang td{display:block;border:0;padding:0}.sb-cvt-bang td.so{display:none}.sb-cvt-bang td.ck{grid-row:1;grid-column:1;padding-top:10px}.sb-cvt-bang td.c-ten{grid-row:1;grid-column:2/-1}" +
            ".sb-cvt-bang td.c-ng{grid-column:1/-1}.sb-cvt-bang td.c-bd{grid-column:1/3}.sb-cvt-bang td.c-han{grid-column:3}.sb-cvt-bang td.c-bd{padding-left:0}.sb-cvt-bang td.c-kq{grid-column:1/-1}.sb-cvt-bang td.c-kh{grid-column:1/-1}.sb-cvt-bang td.c-bd,.sb-cvt-bang td.c-han,.sb-cvt-bang td.c-kh{min-width:0}.sb-cvt .k-datepicker{display:block;width:100%!important;min-width:0!important;max-width:100%}.sb-cvt .k-datepicker .k-picker-wrap{display:block;width:100%;box-sizing:border-box}.sb-cvt .k-datepicker .k-input{width:100%!important;min-width:0;box-sizing:border-box}" +
            ".sb-cvt-bang td.tt{grid-column:1/3;padding-top:6px}.sb-cvt-bang td.c-x{grid-column:3;justify-self:end}" +
            ".sb-cvt-chan{padding:10px}.sb-cvt-chan .tt{display:none}.sb-cvt-chan button{flex:1 1 0;min-width:0}}";
        document.head.appendChild(s);
    }

    /* =========================== KHUNG =========================== */
    function mo(opt) {
        opt = opt || {}; css();
        if (_dangMo) _dangMo.dong();
        var nen = document.createElement("div"); nen.className = "sb-cvt-nen";
        nen.innerHTML =
            "<div class='sb-cvt' role='dialog' aria-modal='true' aria-labelledby='sbCvtTieuDe'>" +
            "<div class='sb-cvt-dau'><span class='ic'><i class='fas fa-file-import' aria-hidden='true'></i></span><div class='tt'><h4 id='sbCvtTieuDe'>Tạo công việc từ tệp</h4>" +
            "<div class='ph'>Biên bản họp, kế hoạch, bảng phân công, ghi âm đã chuyển chữ → tách việc → duyệt → giao hàng loạt (tự xác nhận như «Giao việc mới»)</div></div>" +
            "<button type='button' class='sb-cvt-x' data-c='dong' title='Đóng (Esc)' aria-label='Đóng'>&times;</button></div>" +
            "<div class='sb-cvt-than' data-c='than'><div class='sb-cvt-trong'><i class='fas fa-spinner fa-spin'></i>Đang tải…</div></div>" +
            "<div class='sb-cvt-chan'><span class='tt' data-c='chantt'></span><button type='button' class='nut' data-c='dong'>Đóng</button>" +
            "<button type='button' class='nut chinh' data-c='tao' disabled><i class='fas fa-check' aria-hidden='true'></i><span>Tạo công việc</span></button></div></div>";
        // mở từ trình xem tệp toàn màn (z-index 2147483000) → nổi lên trên, lịch chọn ngày Kendo cũng nổi theo
        var tren = !!$(".xt:not(.xt--nhung)").length;
        if (tren) { nen.style.zIndex = "2147483001"; document.body.classList.add("sb-cvt-tren"); }
        document.body.appendChild(nen);
        var $n = $(nen), c = function (k) { return $n.find("[data-c='" + k + "']"); };
        var st = { ns: [], dong: [], tep: null, tenTep: "", doc: null, cach: "", dangTao: false, daTao: 0 };

        function dong() {
            if (st.dangTao && !confirm("Đang tạo công việc — đóng cửa sổ sẽ dừng ở dòng hiện tại. Vẫn đóng?")) return;
            st.dangTao = false; window.removeEventListener("keydown", phim, true); nen.remove(); if (tren) document.body.classList.remove("sb-cvt-tren"); if (_dangMo && _dangMo.nen === nen) _dangMo = null;
        }
        _dangMo = { nen: nen, dong: dong };
        $n.on("click", "[data-c=dong]", dong);
        $n.on("mousedown", function (e) { if (e.target === nen) dong(); });
        function phim(e) {   // bắt ở pha capture: Esc chỉ đóng popup này, không lọt xuống trình xem tệp / màn bên dưới
            if (e.key !== "Escape") return;
            e.preventDefault(); e.stopImmediatePropagation();
            var dongLich = false;   // lịch chọn ngày của popup đang mở → Esc chỉ đóng lịch
            $n.find("input").each(function () { var w = $(this).data("kendoDatePicker") || $(this).data("kendoDateTimePicker"); var pu = w && (w.popup || (w.dateView && w.dateView.popup)); if (pu && pu.visible()) { w.close(); dongLich = true; } });   // Kendo 2021: lịch ở dateView.popup
            if (!dongLich) dong();
        }
        window.addEventListener("keydown", phim, true);
        nen.addEventListener("keydown", function (e) { if (e.key === "Escape") e.stopPropagation(); });   // Esc đóng lịch chọn ngày (ô trong popup) không lọt xuống trình xem bên dưới

        khoiTao().then(function (k) {
            if (!k.coQuyen) { c("than").html("<div class='sb-cvt-trong'><i class='fas fa-lock'></i>Bạn chưa có thẩm quyền giao việc (lãnh đạo, quản lý, chủ trì hoặc quản lý chấm công dự án).</div>"); return; }
            ve(k);
        }, function (m) { c("than").html("<div class='sb-cvt-trong'>" + esc(m) + "</div>"); });

        function ve(k) {
            var duAnCo = (k.duAn || []).filter(function (d) { return String(d.Id).toLowerCase() === String(opt.duAnId || "").toLowerCase(); })[0];
            c("than").html(
                "<div class='sb-cvt-the'><div class='sb-cvt-l1'>" +
                "<div><label class='n' for='sbCvtDa'>Dự án <span class='text-danger'>*</span></label><select id='sbCvtDa' data-c='da'><option value=''>— Chọn dự án —</option>" +
                (k.duAn || []).map(function (d) { return "<option value='" + esc(d.Id) + "'>" + esc((d.MaDuAn ? d.MaDuAn + " – " : "") + d.TenDuAn) + "</option>"; }).join("") + "</select></div>" +
                "<div><label class='n'>Tệp tài liệu <span class='font-weight-normal'>(Word · Excel · PDF · ảnh chụp / bản scan · .txt)</span></label>" +
                "<div class='sb-cvt-tha' data-c='tha'><i class='fas fa-cloud-upload-alt' aria-hidden='true'></i><span class='ten' data-c='tenTep'>Kéo thả tệp vào đây hoặc</span>" +
                "<button type='button' class='nut' data-c='chon'><i class='far fa-folder-open' aria-hidden='true'></i>Chọn tệp</button>" +
                "<input type='file' data-c='tep' hidden accept='.docx,.docm,.doc,.rtf,.odt,.xlsx,.xlsm,.xls,.ods,.csv,.tsv,.pdf,.txt,.md,.srt,.vtt,text/plain,image/*,.heic,.heif'></div></div>" +
                "</div>" +
                "<details class='sb-cvt-dan' data-c='danhop'><summary><i class='far fa-clipboard' aria-hidden='true'></i> Hoặc dán nội dung (mỗi việc một dòng, có thể ghi «Phụ trách: …», «hạn 25/12»)</summary>" +
                "<div class='h'><textarea data-c='dan' maxlength='60000' placeholder='- Rà soát hồ sơ thanh toán đợt 2 – Phụ trách: Nguyễn Văn A – hạn 20/12&#10;- Hoàn thiện báo cáo tuần @thaoltt88 25/12'></textarea>" +
                "<button type='button' class='nut' data-c='tachdan'><i class='fas fa-stream' aria-hidden='true'></i>Tách việc</button></div></details></div>" +
                "<div class='sb-cvt-the' data-c='congcu' hidden>" +
                "<div class='sb-cvt-cong'><span class='tt' data-c='ketqua'></span>" +
                "<button type='button' class='nut' data-c='ai' title='Gửi phần chữ của tài liệu lên trợ lý AI để tách việc (không gửi danh sách nhân sự)'><i class='fas fa-magic' aria-hidden='true'></i>Tách bằng trợ lý AI</button>" +
                "<button type='button' class='nut' data-c='tudong' hidden><i class='fas fa-undo' aria-hidden='true'></i>Tách tự động</button></div>" +
                "<div class='sb-cvt-ap mt-2'><span>Áp cho dòng đã chọn:</span><select data-c='apns' aria-label='Người thực hiện cho các dòng đã chọn'><option value=''>— Người thực hiện —</option></select>" +
                "<select data-c='apkh' aria-label='Mục kế hoạch cho các dòng đã chọn'><option value=''>— Chọn dự án trước —</option></select><input type='date' data-c='apbd' aria-label='Ngày bắt đầu cho các dòng đã chọn' title='Ngày bắt đầu'><input type='date' data-c='aphan' aria-label='Hạn hoàn thành cho các dòng đã chọn' title='Hạn hoàn thành'>" +
                "<button type='button' class='nut' data-c='ap'><i class='fas fa-check-double' aria-hidden='true'></i>Áp</button>" +
                "<label class='ck'><input type='checkbox' data-c='kem' checked> Đính kèm tệp gốc vào từng việc</label></div></div>" +
                "<div class='sb-cvt-bang' data-c='bang'><div class='sb-cvt-trong'><i class='far fa-file-alt'></i><div>Chọn dự án và tệp tài liệu (hoặc dán nội dung) để tách thành danh sách công việc.</div>" +
                "<div style='font-size:12.5px'>Bảng có cột «Công việc / Nội dung», «Người thực hiện», «Hạn» được nhận tự động; văn bản lấy các dòng gạch đầu / đánh số.</div></div></div>");
            if (window.SBNgayVi && SBNgayVi.quet) try { SBNgayVi.quet(c("congcu")[0]); } catch (e) { }

            c("da").on("change", napNguoi);
            c("chon").on("click", function () { c("tep").trigger("click"); });
            c("tep").on("change", function () { var f = this.files && this.files[0]; this.value = ""; if (f) nhanTep(f); });
            var tha = c("tha")[0];
            ["dragenter", "dragover"].forEach(function (ev) { nen.addEventListener(ev, function (e) { if (e.dataTransfer && Array.prototype.indexOf.call(e.dataTransfer.types || [], "Files") >= 0) { e.preventDefault(); tha.classList.add("is-keo"); } }); });
            ["dragleave", "drop"].forEach(function (ev) { nen.addEventListener(ev, function (e) { if (ev === "dragleave" && e.target !== nen && nen.contains(e.relatedTarget)) return; tha.classList.remove("is-keo"); }); });
            nen.addEventListener("drop", function (e) { if (!e.dataTransfer || !e.dataTransfer.files || !e.dataTransfer.files.length) return; e.preventDefault(); e.stopPropagation(); nhanTep(e.dataTransfer.files[0]); }, true);
            c("tachdan").on("click", function () {
                var s = c("dan").val().trim(); if (!s) { bao("Dán nội dung cần tách việc.", "warning"); return; }
                st.tep = null; st.tenTep = ""; c("tenTep").text("Nội dung dán (" + s.split("\n").length + " dòng)");
                st.doc = docVanBan(s); apDoc(tachCucBo(st.doc), "tự động");
            });
            c("ai").on("click", tachAi);
            c("tudong").on("click", function () { if (st.doc) apDoc(tachCucBo(st.doc), "tự động"); });
            c("ap").on("click", apChung);
            c("tao").on("click", tao);
            c("bang").on("change input", "[data-f]", function () {
                var $t = $(this), i = +$t.closest("tr").attr("data-i"), d = st.dong[i]; if (!d) return;
                var f = $t.attr("data-f");
                if (f === "chon") d.chon = this.checked; else d[f] = $t.val();
                if (f === "nguoiId") { d.tuKhop = false; $t.toggleClass("thieu", !d.nguoiId); $t.closest("td").find(".goi").remove(); }
                if (f === "mucId") { d.tuKhopMuc = false; var mm = mucCua(d.mucId); $t.closest("td").find(".dv").text(mm ? (mm.DonVi || "") : ""); }
                if (f === "mucId" || f === "sl" || f === "chon") capNhatGoiKl();
                $t.closest("tr").toggleClass("is-bo", !d.chon);
                demNut();
            });
            c("bang").on("click", ".xoa", function () { st.dong.splice(+$(this).closest("tr").attr("data-i"), 1); veBang(); });
            c("bang").on("click", "[data-c=themdong]", function () { st.dong.push({ ten: "", nguoiId: "", nguoiChu: "", batDau: isoNgay(new Date()), han: isoNgay(new Date(Date.now() + 2 * 864e5)), ketQua: "", chon: true, mucId: "", sl: "" }); veBang(); c("bang").find("tr:last input[data-f=ten]").trigger("focus"); });
            c("bang").on("change", "[data-c=chontat]", function () { var on = this.checked; st.dong.forEach(function (d) { if (!d.xong) d.chon = on; }); veBang(); });

            // mặc định thông minh: dự án truyền vào → dự án dùng lần trước (còn trong thẩm quyền) → dự án duy nhất; nhớ cả tuỳ chọn «Đính kèm tệp gốc»
            var nho = {}; try { nho = JSON.parse(localStorage.getItem("sbCvtNho") || "{}") || {}; } catch (e) { }
            var truoc = !duAnCo && nho.da ? (k.duAn || []).filter(function (d) { return String(d.Id).toLowerCase() === String(nho.da).toLowerCase(); })[0] : null;
            if (nho.kem === false) c("kem").prop("checked", false);
            c("da").add(c("kem")).on("change", function () { try { localStorage.setItem("sbCvtNho", JSON.stringify({ da: c("da").val() || nho.da || "", kem: c("kem").prop("checked") })); } catch (e) { } });
            if (duAnCo || truoc) c("da").val((duAnCo || truoc).Id).trigger("change"); else if ((k.duAn || []).length === 1) c("da").val(k.duAn[0].Id).trigger("change");
            if (opt.tep) nhanTep(opt.tep);
        }

        function napNguoi() {
            var da = c("da").val(); st.ns = []; st.kh = []; st.khDaNap = false;
            c("apns").html("<option value=''>" + (da ? "Đang tải…" : "— Chọn dự án trước —") + "</option>");
            c("apkh").html("<option value=''>" + (da ? "Đang tải…" : "— Chọn dự án trước —") + "</option>");
            st.dong.forEach(function (x) { if (!x.xong) { x.mucId = ""; x.tuKhopMuc = false; } });   // đổi dự án: mục kế hoạch dự án cũ không còn dùng được
            if (!da) { veBang(); return; }
            klGoi("kh", { DuAnId: da }).then(function (d) {   // mục Dự trù công việc của dự án (cùng nguồn popup Giao việc mới)
                if (c("da").val() !== da) return;
                st.kh = bo(d, 0); st.khDaNap = true;
                c("apkh").html(st.kh.length ? "<option value=''>— Mục kế hoạch —</option><option value='~'>Giao tự do (bỏ mục)</option>" + opMuc("") : "<option value=''>Dự án chưa có dự trù công việc</option>");
                st.dong.forEach(function (x) { if (!x.xong && !x.mucId) khopMucDong(x); });
                veBang();
            }, function () { if (c("da").val() !== da) return; st.khDaNap = true; c("apkh").html("<option value=''>Lỗi tải kế hoạch</option>"); veBang(); });
            klGoi("gvm-nhansu", { DuAnId: da }).then(function (d) {
                if (c("da").val() !== da) return;
                st.ns = bo(d, 0);
                c("apns").html("<option value=''>— Người thực hiện —</option>" + opNguoi(""));
                st.dong.forEach(function (x) { if (!x.xong && (!x.nguoiId || x.tuKhop)) khop(x); });
                veBang();
            }, function (m) { bao(m, "error"); c("apns").html("<option value=''>Lỗi tải nhân sự</option>"); });
        }
        function opNguoi(chon) {
            var trong = st.ns.filter(function (n) { return n.TrongDuAn; }), ngoai = st.ns.filter(function (n) { return !n.TrongDuAn; });
            var op = function (n) { return "<option value='" + esc(n.Id) + "'" + (String(n.Id) === String(chon) ? " selected" : "") + ">" + esc(n.Ten || n.UserName) + (n.PhongBan ? " — " + esc(n.PhongBan) : "") + "</option>"; };
            return (trong.length ? "<optgroup label='Được phân công dự án'>" + trong.map(op).join("") + "</optgroup>" : "") +
                (ngoai.length ? "<optgroup label='" + (trong.length ? "Nhân sự khác" : "Nhân sự") + "'>" + ngoai.map(op).join("") + "</optgroup>" : "");
        }
        function khop(x) {
            var n = x.nguoiChu ? khopNguoi(x.nguoiChu, st.ns, false) : null;
            if (!n) n = khopNguoi(x.ten, st.ns, true);   // tên người đầy đủ nằm ngay trong dòng việc
            x.nguoiId = n ? String(n.Id) : ""; x.tuKhop = !!n;
        }
        function khopMucDong(x) { var m = khopMuc(x.ten, st.kh); x.mucId = m ? String(m.DmCongViecId) : ""; x.tuKhopMuc = !!m; }
        function mucCua(id) { if (!id) return null; id = String(id).toLowerCase(); return (st.kh || []).filter(function (m) { return String(m.DmCongViecId).toLowerCase() === id; })[0] || null; }
        function soVi(n) { return (Math.round((+n || 0) * 100) / 100).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
        function opMuc(chon) {
            return (st.kh || []).map(function (m) {
                return "<option value='" + esc(m.DmCongViecId) + "'" + (String(m.DmCongViecId).toLowerCase() === String(chon || "").toLowerCase() ? " selected" : "") + ">" +
                    esc(m.TenGoi) + " · còn " + soVi(m.ConDuocGiao) + " " + esc(m.DonVi || "") + "</option>";
            }).join("");
        }
        function conLaiMuc(id) {   // còn được giao (máy chủ, lúc nạp) − khối lượng các dòng đang chọn / vừa giao trong popup này
            var m = mucCua(id); if (!m) return null;
            var dung = 0; st.dong.forEach(function (d) { if (d.mucId && String(d.mucId).toLowerCase() === String(id).toLowerCase() && (d.chon || d.xong)) { var v = docSo(d.sl); if (v > 0) dung += v; } });
            return (+m.ConDuocGiao || 0) - dung;
        }
        function goiKl(d) {   // dòng nhắc dưới ô khối lượng
            var m = mucCua(d.mucId), v = docSo(d.sl);
            if (d.xong) return "<div class='goi'>" + (m ? esc(m.TenGoi) + (v > 0 ? " · " + soVi(v) + " " + esc(m.DonVi || "") : "") : "Giao tự do") + "</div>";
            if (!m) return d.sl && !(v > 0) ? "<div class='goi do'>Khối lượng phải là số lớn hơn 0</div>" : "<div class='goi'>" + (st.kh && st.kh.length ? "Giao tự do — không trừ kế hoạch" : st.khDaNap ? "Dự án chưa có dự trù — giao tự do" : "") + "</div>";
            if (!(v > 0)) return "<div class='goi do'>Nhập khối lượng giao (" + esc(m.DonVi || "đơn vị") + ")" + (d.tuKhopMuc ? " · mục tự khớp theo tên" : "") + "</div>";
            var con = conLaiMuc(d.mucId), gio = m.GioMoiDonVi != null ? v * (+m.GioMoiDonVi) : null;
            return "<div class='goi" + (con < -1e-9 ? " do" : "") + "'>" + (gio != null ? "≈ " + soVi(gio) + " giờ · " : "") +
                (con < -1e-9 ? "vượt kế hoạch " + soVi(-con) + " " + esc(m.DonVi || "") + " — vẫn tạo được" : "còn " + soVi(con) + " " + esc(m.DonVi || "") + " sau các dòng này") + (d.tuKhopMuc ? " · tự khớp" : "") + "</div>";
        }
        function capNhatGoiKl() {
            c("bang").find("tr[data-i]").each(function () {
                var d = st.dong[+this.getAttribute("data-i")]; if (!d || d.xong) return;
                $(this).find("td.c-kh .goi").replaceWith(goiKl(d));
                $(this).find("[data-f=sl]").toggleClass("thieu", !!(d.mucId && !(docSo(d.sl) > 0)));
            });
        }

        function nhanTep(f) {
            st.tep = f; st.tenTep = f.name; c("tenTep").text(f.name + " · " + (f.size < 1048576 ? Math.max(1, Math.round(f.size / 1024)).toLocaleString("vi-VN") + " KB" : (f.size / 1048576).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " MB"));
            c("bang").html("<div class='sb-cvt-trong'><i class='fas fa-spinner fa-spin'></i><span data-c='tiendo'>Đang đọc tệp…</span></div>");
            docTep(f, function (m) { if (st.tep === f) c("tiendo").text(m); }).then(function (doc) {
                if (st.tep !== f) return;   // đã chọn tệp khác trong lúc đọc / nhận dạng
                st.doc = doc; apDoc(tachCucBo(doc), "tự động" + (doc.ocr ? " · nhận dạng chữ từ bản scan — nên kiểm lại" + (doc.ghiChu ? ", " + doc.ghiChu : "") : ""));
            }, function (e) {
                if (st.tep !== f) return;
                st.doc = null; st.dong = []; c("congcu").prop("hidden", true);
                c("bang").html("<div class='sb-cvt-trong'><i class='fas fa-exclamation-triangle'></i>" + esc(e && e.message || "Không đọc được tệp.") + "</div>"); demNut();
            });
        }
        function apDoc(ds, cach) {
            var homNay = isoNgay(new Date()), han2 = isoNgay(new Date(Date.now() + 2 * 864e5)), tenGoc = st.tenTep ? "Theo tài liệu «" + st.tenTep + "»" : "";
            st.cach = cach;
            st.dong = ds.map(function (v) {
                var bd = hopLeIso(v.batDau) || homNay, han = hopLeIso(v.han) || (bd > han2 ? bd : han2);
                if (han < bd) han = bd;
                var x = { ten: String(v.ten || "").slice(0, 500), nguoiChu: String(v.nguoiChu || "").slice(0, 100), batDau: bd, han: han, ketQua: String(v.ketQua || "").slice(0, 1500) || tenGoc, chon: true,
                    mucId: "", sl: v.sl != null && v.sl > 0 ? String(+Number(v.sl).toFixed(4)) : "" };
                khop(x); khopMucDong(x); return x;
            });
            c("congcu").prop("hidden", false);
            c("tudong").prop("hidden", /^tự động/.test(cach));
            veBang();
        }
        function veBang() {
            var tongChu = st.doc ? st.doc.khoi.length : 0;
            c("ketqua").html(st.doc ? "Tách được <b>" + st.dong.length + "</b> việc" + (st.cach ? " (cách tách: " + esc(st.cach) + ")" : "") +
                (st.dong.length ? " · <b>" + st.dong.filter(function (d) { return d.nguoiId; }).length + "</b> dòng đã khớp người thực hiện" : "") +
                (tongChu && !st.dong.length ? " — không thấy dòng việc rõ ràng; thử «Tách bằng trợ lý AI» hoặc «＋ Thêm dòng»." : "") : "");
            if (!st.doc && !st.dong.length) { demNut(); return; }
            var coXong = st.dong.some(function (d) { return d.xong; });
            var h = "<table><thead><tr><th class='ck'><input type='checkbox' data-c='chontat' aria-label='Chọn tất cả'" + (st.dong.length && st.dong.every(function (d) { return d.chon || d.xong; }) ? " checked" : "") + "></th><th class='so'>#</th>" +
                "<th style='min-width:280px'>Tên công việc <span class='text-danger'>*</span></th><th style='min-width:220px'>Người thực hiện <span class='text-danger'>*</span></th>" +
                "<th style='min-width:250px'>Mục kế hoạch · Khối lượng</th><th style='width:150px'>Bắt đầu</th><th style='width:150px'>Hạn hoàn thành</th><th style='min-width:220px'>Kết quả cần đạt <span class='text-danger'>*</span></th>" + (coXong ? "<th>Kết quả tạo</th>" : "<th></th>") + "<th></th></tr></thead><tbody>";
            st.dong.forEach(function (d, i) { h += hangHtml(d, i); });
            h += "</tbody></table><button type='button' class='nut sb-cvt-them' data-c='themdong'><i class='fas fa-plus' aria-hidden='true'></i>Thêm dòng</button>";
            c("bang").html(h);
            if (window.SBNgayVi && SBNgayVi.quet) try { SBNgayVi.quet(c("bang")[0]); } catch (e) { }
            demNut();
        }
        function hangHtml(d, i) {
            var khoa = d.xong ? " disabled" : "";
                return "<tr data-i='" + i + "' class='" + (d.xong ? "is-xong" : d.loi ? "is-loi" : !d.chon ? "is-bo" : "") + "'>" +
                    "<td class='ck'><input type='checkbox' data-f='chon' aria-label='Chọn dòng " + (i + 1) + "'" + (d.chon && !d.xong ? " checked" : "") + khoa + "></td><td class='so'>" + (i + 1) + "</td>" +
                    "<td class='c-ten'><input type='text' data-f='ten' maxlength='500' value='" + esc(d.ten) + "' aria-label='Tên công việc'" + khoa + "></td>" +
                    "<td class='c-ng'><select data-f='nguoiId' class='" + (d.nguoiId || d.xong ? "" : "thieu") + "' aria-label='Người thực hiện'" + khoa + "><option value=''>" + (st.ns.length ? "— Chọn —" : (c("da").val() ? "Đang tải…" : "— Chọn dự án trước —")) + "</option>" + opNguoi(d.nguoiId) + "</select>" +
                    (d.nguoiChu && !d.xong ? "<div class='goi" + (d.nguoiId ? "" : " do") + "'>Theo tài liệu: «" + esc(d.nguoiChu) + "»" + (d.nguoiId ? (d.tuKhop ? " · tự khớp" : "") : " — chưa khớp ai") + "</div>" : (d.tuKhop && !d.xong ? "<div class='goi'>Tự khớp theo tên trong dòng</div>" : "")) + "</td>" +
                    "<td class='c-kh'><select data-f='mucId' aria-label='Mục kế hoạch'" + khoa + (st.kh && st.kh.length ? "" : " disabled") + "><option value=''>" + (st.kh && st.kh.length ? "— Giao tự do —" : st.khDaNap || !c("da").val() ? "— Không có mục kế hoạch —" : "Đang tải…") + "</option>" + opMuc(d.mucId) + "</select>" +
                    "<div class='kl'><input type='text' inputmode='decimal' data-f='sl' maxlength='20' value='" + esc(d.sl || "") + "' placeholder='Khối lượng' aria-label='Khối lượng giao' class='" + (!d.xong && d.mucId && !(docSo(d.sl) > 0) ? "thieu" : "") + "'" + khoa + "><span class='dv'>" + esc((mucCua(d.mucId) || {}).DonVi || "") + "</span></div>" + goiKl(d) + "</td>" +
                    "<td class='c-bd'><input type='date' data-f='batDau' value='" + esc(d.batDau) + "' aria-label='Ngày bắt đầu'" + khoa + "></td>" +
                    "<td class='c-han'><input type='date' data-f='han' value='" + esc(d.han) + "' aria-label='Hạn hoàn thành'" + khoa + "></td>" +
                    "<td class='c-kq'><input type='text' data-f='ketQua' maxlength='1500' value='" + esc(d.ketQua) + "' aria-label='Kết quả cần đạt'" + khoa + "></td>" +
                    "<td class='tt'>" + (d.xong ? "<span class='ok'><i class='fas fa-check-circle'></i> Đã giao</span>" + (d.loi ? "<br><span class='loi'>" + esc(d.loi) + "</span>" : "") : d.loi ? "<span class='loi'>" + esc(d.loi) + "</span>" : d.dang ? "<i class='fas fa-spinner fa-spin'></i> Đang tạo…" : "") + "</td>" +
                    "<td class='c-x'>" + (d.xong ? "" : "<button type='button' class='xoa' title='Bỏ dòng' aria-label='Bỏ dòng " + (i + 1) + "'><i class='far fa-trash-alt'></i></button>") + "</td></tr>";
        }
        function veDong(d) {   // cập nhật MỘT dòng (khi đang tạo) — không vẽ lại cả bảng / ô ngày
            var i = st.dong.indexOf(d), $tr = c("bang").find("tr[data-i='" + i + "']"); if (i < 0 || !$tr.length) return;
            var $moi = $(hangHtml(d, i)); $tr.replaceWith($moi);
            if (window.SBNgayVi && SBNgayVi.quet) try { SBNgayVi.quet($moi[0]); } catch (e) { }
        }
        function hopLe(d) {
            var v = docSo(d.sl);
            return d.chon && !d.xong && d.ten.trim() && d.nguoiId && hopLeIso(d.batDau) && hopLeIso(d.han) && d.han >= d.batDau && d.ketQua.trim() &&
                (d.sl ? v > 0 : !mucCua(d.mucId));   // có mục kế hoạch → bắt buộc khối lượng > 0 (như Giao việc mới); giao tự do khối lượng tuỳ chọn
        }
        function demNut() {
            var chon = st.dong.filter(function (d) { return d.chon && !d.xong; }), du = chon.filter(hopLe);
            c("tao").prop("disabled", st.dangTao || !du.length || !c("da").val()).find("span").text(st.dangTao ? "Đang tạo…" : du.length ? "Tạo " + du.length + " công việc" : "Tạo công việc");
            c("chantt").text(chon.length > du.length ? (chon.length - du.length) + " dòng đã chọn còn thiếu tên / người / ngày / kết quả cần đạt / khối lượng — sẽ không tạo." : st.daTao ? "Đã tạo " + st.daTao + " công việc." : "");
        }
        function apChung() {
            var ns = c("apns").val(), bd = c("apbd").val(), han = c("aphan").val(), kh = c("apkh").val(), n = 0;
            if (!ns && !bd && !han && !kh) { bao("Chọn người thực hiện, mục kế hoạch hoặc ngày để áp.", "warning"); return; }
            st.dong.forEach(function (d) { if (!d.chon || d.xong) return; n++; if (ns) { d.nguoiId = ns; d.tuKhop = false; } if (kh) { d.mucId = kh === "~" ? "" : kh; d.tuKhopMuc = false; } if (bd) d.batDau = bd; if (han) d.han = han; if (d.han < d.batDau) d.han = d.batDau; });
            veBang(); bao("Đã áp cho " + n + " dòng.");
        }
        function tachAi() {
            if (!st.doc) { bao("Chọn tệp hoặc dán nội dung trước.", "warning"); return; }
            var chu = chuCuaDoc(st.doc); if (!chu) { bao("Tài liệu không có chữ.", "warning"); return; }
            var cat = chu.length > TOI_DA_CHU_AI;
            var $b = c("ai").prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>Đang tách…");
            $.ajax({ url: AI, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify({ VanBan: chu.slice(0, TOI_DA_CHU_AI), TenTep: st.tenTep || "Nội dung dán" }) })
                .then(function (r) {
                    if (!r || !r.IsSuccess) {
                        if (r && r.Message === "CHUA_BAT") { bao("Trợ lý AI chưa được bật trên máy chủ — đang dùng cách tách tự động.", "warning"); return; }
                        bao((r && r.Message) || "Trợ lý AI không trả kết quả.", "error"); return;
                    }
                    var ts = null; try { ts = typeof r.Data.ThamSo === "string" ? JSON.parse(r.Data.ThamSo) : r.Data.ThamSo; } catch (e) { }
                    var items = ts && Array.isArray(ts.items) ? ts.items : [];
                    if (!items.length) { bao("Trợ lý AI không thấy việc cần làm trong tài liệu.", "warning"); return; }
                    apDoc(items.slice(0, TOI_DA_VIEC).map(function (x) { return { ten: x.ten, nguoiChu: x.nguoi, batDau: x.bat_dau, han: x.han, ketQua: x.ket_qua }; }), "trợ lý AI" + (cat ? ", chỉ " + (TOI_DA_CHU_AI / 1000) + " nghìn ký tự đầu" : ""));
                }, function () { bao("Mất kết nối, hãy thử lại.", "error"); })
                .always(function () { $b.prop("disabled", false).html("<i class='fas fa-magic' aria-hidden='true'></i>Tách bằng trợ lý AI"); });
        }
        function taiTep(thuMuc) {
            var fd = new FormData(); fd.append("FolderName", thuMuc); fd.append("file", st.tep, st.tep.name);
            return $.ajax({ type: "POST", url: "/Home/UploadFile", contentType: false, processData: false, data: fd, global: false })
                .then(function (r) { return r && r.IsSuccess ? r : $.Deferred().reject((r && r.Message) || "Không tải được tệp đính kèm.").promise(); },
                      function () { return $.Deferred().reject("Không tải được tệp đính kèm.").promise(); });
        }
        function tao() {
            var da = c("da").val(), ds = st.dong.filter(hopLe), kem = !!(st.tep && c("kem").prop("checked"));
            if (!da || !ds.length || st.dangTao) return;
            st.dangTao = true; demNut();
            var ok = 0, loi = 0, i = 0;
            (function tiep() {
                if (!st.dangTao || i >= ds.length) return xong();
                var d = ds[i++], thuMuc = kem ? uuid() : null;
                d.dang = true; d.loi = ""; veDong(d);
                (kem ? taiTep(thuMuc) : $.Deferred().resolve().promise()).then(function () {
                    return $.ajax({ url: LUU, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
                        data: JSON.stringify(function () {
                            var m = mucCua(d.mucId), v = docSo(d.sl);
                            return { DuAnId: da, NguoiId: d.nguoiId, TenCongViec: d.ten.trim(), TuNgay: d.batDau, DenNgay: d.han, MucUuTien: 2, KetQuaCanDat: d.ketQua.trim(), ThuMucTep: thuMuc,
                                DmCongViecId: m ? m.DmCongViecId : null, DonVi: m ? (m.DonVi || null) : null, KhoiLuong: v > 0 ? v : null,
                                GioMoiDonVi: m && m.GioMoiDonVi != null && isFinite(+m.GioMoiDonVi) ? +m.GioMoiDonVi : null };
                        }()) })
                        .then(function (r) { return r && r.IsSuccess ? r : $.Deferred().reject((r && r.Message) || "Không tạo được việc.").promise(); },
                              function () { return $.Deferred().reject("Mất kết nối.").promise(); });
                }).then(function (r) { d.xong = true; d.chon = false; d.congViecId = r.CongViecId; if (r.CanhBao) d.loi = r.CanhBao; if (r.NgayLui) d.loi = (d.loi ? d.loi + " " : "") + "Ngày bắt đầu đã đổi: " + r.NgayLui + " (sớm hơn mức cho phép)."; ok++; st.daTao++; },
                        function (m) { d.loi = String(m || "Lỗi"); loi++; })
                  .always(function () { d.dang = false; veDong(d); demNut(); tiep(); });
            })();
            function xong() {
                st.dangTao = false; veBang();
                if (ok) {
                    bao("Đã giao " + ok + " công việc — đã xác nhận, người được giao nhận thông báo." + (loi ? " " + loi + " dòng lỗi, xem cột «Kết quả tạo»." : ""), loi ? "warning" : "success");
                    try { window.dispatchEvent(new CustomEvent("sb:giaoviec-moi", { detail: { SoViec: ok, DuAnId: da, TuTep: true } })); } catch (e) { }
                    if (typeof opt.khiXong === "function") try { opt.khiXong({ SoViec: ok, SoLoi: loi, DuAnId: da }); } catch (e) { }
                } else if (loi) bao("Chưa tạo được việc nào — xem lỗi ở cột «Kết quả tạo».", "error");
            }
        }
        return _dangMo;
    }

    /* nút khai báo [data-sb-cv-tutep]: hiện khi có thẩm quyền giao việc */
    function coQuyen() { return khoiTao().then(function (k) { return k.coQuyen; }, function () { return false; }); }
    function ganNut(root) {
        var $b = $(root || document).find("[data-sb-cv-tutep]").not("[data-sb-cvt-gan]");
        if (!$b.length) return;
        $b.attr("data-sb-cvt-gan", "1");
        coQuyen().then(function (ok) { if (ok) $b.prop("hidden", false).removeClass("d-none"); else $b.remove(); });
    }
    $(document).on("click", "[data-sb-cv-tutep]", function (e) { e.preventDefault(); mo({ duAnId: $(this).attr("data-du-an-id") || null }); });
    $(function () { ganNut(document); });

    window.SBCvTuTep = { mo: mo, coQuyen: coQuyen, ganNut: ganNut, _tach: { khopMuc: khopMuc, docSo: docSo, docVanBan: docVanBan, docCsv: docCsv, tachCucBo: tachCucBo, tachDong: tachDong, khopNguoi: khopNguoi, ngayTuChu: ngayTuChu } };
})();

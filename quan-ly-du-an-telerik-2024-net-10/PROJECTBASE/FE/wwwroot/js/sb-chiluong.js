/* ===== SmartBee — Chi lương tháng (30/11/2026) =====
   Nhập file chuyển khoản lương (xlsx/csv) → /Luong/ClApi/nhap → khớp người ở BE → HR_TRALUONG_THANG.
   Đọc xlsx ngay trên trình duyệt bằng JSZip (đã nạp ở _Layout): tự nhận cột họ tên / số tài khoản / số tiền / nội dung.
   Màn: Views/Luong/ChiLuongThang.cshtml. Quyền kiểm ở BE (ceo / quản trị). */
(function (w, d) {
    "use strict";
    var $ = function (s, g) { return (g || d).querySelector(s); }, $$ = function (s, g) { return Array.prototype.slice.call((g || d).querySelectorAll(s)); };
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var TIEN = function (v) { return v == null || v === "" ? "" : Number(v).toLocaleString("vi-VN"); };
    var LOAI = { 1: "Chính thức", 2: "Thử việc", 3: "Cộng tác viên", 4: "Tập sự", 5: "Thực tập", 6: "Không trả lương", 7: "Lương theo ngày", 8: "Khoán theo tháng" };
    var st = { nam: 0, thang: 0, tab: "CHUA", du: null, canh: null, ns: [], nsTheoNhan: {}, khoa: false, tep: [] };

    function goi(id, tham) {
        return fetch("/Luong/ClApi/" + id, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(tham || {}) })
            .then(function (r) { if (!r.ok) throw new Error("Máy chủ trả lỗi " + r.status); return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Không thực hiện được."); return r.Data; });
    }
    function bao(ok, msg) {
        if (ok && w.showSuccessNotify) return w.showSuccessNotify(msg);
        if (!ok && w.showErrorNotify) return w.showErrorNotify(msg);
        alert(msg);
    }
    function hoi(msg, ok) {
        if (w.xoFunc && w.xoFunc.confirmDialogYesNo) return w.xoFunc.confirmDialogYesNo(msg, "Xác nhận", ok);
        if (confirm(msg)) ok();
    }

    // ---------- Đọc file ----------
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function soTien(v) {
        if (typeof v === "number") return v;
        var s = String(v == null ? "" : v).trim(); if (!s) return null;
        s = s.replace(/\s|đ|vnd/gi, "");
        if (/^-?\d{1,3}([.,]\d{3})+$/.test(s)) s = s.replace(/[.,]/g, "");
        else s = s.replace(/,/g, "");
        var n = Number(s); return isFinite(n) ? n : null;
    }
    function cotSo(c) { var n = 0, s = c.replace(/\d+/g, ""); for (var i = 0; i < s.length; i++) n = n * 26 + (s.charCodeAt(i) - 64); return n - 1; }
    function docXml(txt) { return new DOMParser().parseFromString(txt, "application/xml"); }
    // JSZip v3 (loadAsync) hoặc v2 kèm Kendo (new JSZip(buf), file().asText())
    function moZip(file) {
        return file.arrayBuffer().then(function (buf) {
            var Z = w.JSZip;
            if (typeof Z.loadAsync === "function") return Z.loadAsync(buf).then(function (z) {
                return { ds: Object.keys(z.files), doc: function (p) { var f = z.file(p); return f ? f.async("string") : Promise.resolve(""); } };
            });
            var z2 = new Z(buf);
            return { ds: Object.keys(z2.files), doc: function (p) { var f = z2.file(p); return Promise.resolve(f ? f.asText() : ""); } };
        });
    }
    function docXlsx(file) {
        if (!w.JSZip) return Promise.reject(new Error("Thiếu thư viện đọc Excel (JSZip)."));
        return moZip(file).then(function (zip) {
            return Promise.all([zip.doc("xl/sharedStrings.xml"), zip.doc("xl/workbook.xml"), zip.doc("xl/_rels/workbook.xml.rels")]).then(function (a) {
                var chuoi = a[0] ? $$("si", docXml(a[0])).map(function (si) { return $$("t", si).map(function (t) { return t.textContent; }).join(""); }) : [];
                var dich = {}; if (a[2]) $$("Relationship", docXml(a[2])).forEach(function (r) { dich[r.getAttribute("Id")] = r.getAttribute("Target"); });
                var sheets = a[1] ? $$("sheet", docXml(a[1])).map(function (s) {
                    var t = dich[s.getAttribute("r:id")] || dich[s.getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships", "id")] || "";
                    return { ten: s.getAttribute("name"), duong: t ? ("xl/" + t.replace(/^\/?xl\//, "").replace(/^\//, "")) : "" };
                }) : [];
                if (!sheets.length) sheets = zip.ds.filter(function (k) { return /^xl\/worksheets\/sheet\d+\.xml$/.test(k); }).map(function (k) { return { ten: k, duong: k }; });
                return Promise.all(sheets.map(function (s) {
                    return zip.doc(s.duong).then(function (x) {
                        var bang = [];
                        if (!x) return { ten: s.ten, bang: bang };
                        $$("row", docXml(x)).forEach(function (r) {
                            var dong = [];
                            $$("c", r).forEach(function (c) {
                                var i = cotSo(c.getAttribute("r") || "A1"), t = c.getAttribute("t"), v = $("v", c), val = v ? v.textContent : "";
                                if (t === "s") val = chuoi[+val] || "";
                                else if (t === "inlineStr") val = $$("t", c).map(function (q) { return q.textContent; }).join("");
                                else if (t !== "str" && val !== "" && !isNaN(+val)) val = +val;
                                dong[i] = val;
                            });
                            bang[(+r.getAttribute("r") || bang.length + 1) - 1] = dong;
                        });
                        return { ten: s.ten, bang: bang };
                    });
                }));
            });
        });
    }
    function docCsv(file) {
        return file.text().then(function (t) {
            var dong = [], r = [], o = "", q = false;
            for (var i = 0; i < t.length; i++) {
                var c = t[i];
                if (q) { if (c === '"') { if (t[i + 1] === '"') { o += '"'; i++; } else q = false; } else o += c; }
                else if (c === '"') q = true; else if (c === "," || c === ";" || c === "\t") { r.push(o); o = ""; }
                else if (c === "\n") { r.push(o); dong.push(r); r = []; o = ""; } else if (c !== "\r") o += c;
            }
            if (o || r.length) { r.push(o); dong.push(r); }
            return [{ ten: file.name, bang: dong }];
        });
    }
    // Tìm bảng chuyển khoản trong các sheet: dòng tiêu đề có "số tài khoản"/"thụ hưởng"/"họ và tên"/"số tiền"
    function tachSheet(sh) {
        var b = sh.bang || [];
        for (var h = 0; h < Math.min(b.length, 30); h++) {
            var row = b[h] || [], n = row.map(function (x) { return boDau(x); });
            var cTen = n.findIndex(function (x) { return /ten (don vi |nguoi )?(thu huong|nhan)|ho (va )?ten|beneficiary name|account name/.test(x); });
            var cStk = n.findIndex(function (x) { return /so tai khoan|so tk|account (no|number)/.test(x); });
            if (cTen < 0 && cStk < 0) continue;
            var cTien = n.findIndex(function (x) { return /so tien|amount|thuc (linh|lanh)/.test(x); });
            var cNd = n.findIndex(function (x) { return /chi tiet|noi dung|dien giai|payment detail|description/.test(x); });
            var data = [];
            for (var i = h + 1; i < b.length; i++) {
                var r = b[i] || [];
                var ten = cTen >= 0 ? String(r[cTen] == null ? "" : r[cTen]).trim() : "", stk = cStk >= 0 ? String(r[cStk] == null ? "" : r[cStk]).replace(/\D/g, "") : "";
                if (!ten && !stk) continue;
                if (/^(tong|cong|total)/.test(boDau(ten))) continue;
                var tien = cTien >= 0 ? soTien(r[cTien]) : null;
                if (tien == null) {   // mẫu ngân hàng không ghi tiêu đề cột số tiền: lấy ô số lớn đầu tiên sau cột tên
                    for (var k = Math.max(cTen, cStk) + 1; k < r.length; k++) { var v = soTien(r[k]); if (v != null && v >= 1000 && String(r[k]).replace(/\D/g, "") !== stk) { tien = v; break; } }
                }
                if (tien == null && !stk) continue;
                data.push({ Dong: i + 1, HoTen: ten, SoTaiKhoan: stk, SoTien: tien, NoiDung: cNd >= 0 ? String(r[cNd] == null ? "" : r[cNd]).trim() : "" });
            }
            if (data.length) return { sheet: sh.ten, dong: data };
        }
        return null;
    }
    function docTep(file) {
        var duoi = (file.name.split(".").pop() || "").toLowerCase();
        var p;
        try { p = duoi === "csv" ? docCsv(file) : duoi === "xlsx" ? docXlsx(file) : Promise.reject(new Error("Chỉ nhận .xlsx hoặc .csv (file .xls: lưu lại thành .xlsx).")); }
        catch (e) { p = Promise.reject(e); }
        return p.then(function (sheets) {
            var kq = []; sheets.forEach(function (s) { var t = tachSheet(s); if (t) kq.push(t); });
            if (!kq.length) throw new Error("Không tìm thấy bảng chuyển khoản (cần cột Họ tên/Tên thụ hưởng hoặc Số tài khoản).");
            // nhiều sheet có bảng: lấy sheet đầu tiên (thường là danh sách giao dịch); báo số sheet bỏ qua
            return { ten: file.name, sheet: kq[0].sheet, dong: kq[0].dong, khac: kq.length - 1 };
        });
    }

    function xemTruoc(files) {
        if (st.khoa) return bao(false, "Tháng đã khoá, mở khoá trước khi nhập.");
        var vung = $("#clXem"); vung.innerHTML = '<div class="cl-xem-tep">Đang đọc ' + files.length + " file…</div>";
        Promise.all(files.map(function (f) { return docTep(f).then(function (x) { return x; }, function (e) { return { ten: f.name, loi: e.message }; }); })).then(function (ds) {
            st.tep = ds.filter(function (x) { return !x.loi; });
            var h = ds.map(function (x) {
                if (x.loi) return '<div class="cl-tep"><b>' + E(x.ten) + '</b><span class="cl-loi">' + E(x.loi) + "</span></div>";
                var tong = x.dong.reduce(function (a, r) { return a + (r.SoTien || 0); }, 0);
                return '<div class="cl-tep"><b>' + E(x.ten) + "</b><span>sheet «" + E(x.sheet) + "» · " + x.dong.length + " dòng · " + TIEN(tong) + " đ" + (x.khac ? " · bỏ qua " + x.khac + " sheet khác" : "") + "</span></div>";
            }).join("");
            vung.innerHTML = '<div class="cl-xem-tep">' + h + (st.tep.length ? '<div style="margin-top:8px;display:flex;gap:10px;flex-wrap:wrap"><button type="button" class="btn btn-primary" id="clNhap"><i class="fas fa-check"></i> Nhập ' + st.tep.length + " file vào tháng " + st.thang + "/" + st.nam + '</button><button type="button" class="btn btn-light" id="clHuyXem">Huỷ</button></div>' : "") + "</div>";
            var n = $("#clNhap"); if (n) n.onclick = nhap;
            var hx = $("#clHuyXem"); if (hx) hx.onclick = function () { st.tep = []; vung.innerHTML = ""; };
        });
    }
    function nhap() {
        var nut = $("#clNhap"); if (nut) nut.disabled = true;
        var ds = st.tep.slice(), kq = [];
        (function tiep() {
            var t = ds.shift();
            if (!t) {
                st.tep = []; $("#clXem").innerHTML = "";
                bao(true, kq.join(" · ")); return tai();
            }
            goi("nhap", { Nam: st.nam, Thang: st.thang, TenFile: t.ten, Dong: t.dong }).then(function (r) {
                kq.push(t.ten + ": " + (r ? r.SoKhop + "/" + r.SoDong + " khớp" : "đã nhập")); tiep();
            }, function (e) { bao(false, t.ten + ": " + e.message); if (nut) nut.disabled = false; tai(); });
        })();
    }

    // ---------- Hiển thị ----------
    function kpi() {
        var t = (st.du && st.du.TomTat) || {};
        $("#clKpi").innerHTML = [
            ["Người được trả lương", (t.SoNguoi || 0) + (t.SoNguoi ? ' <span class="cl-muted">(' + (t.SoNV || 0) + " NV · " + Math.max(0, (t.SoNguoi || 0) - (t.SoNV || 0)) + " CTV)</span>" : ""), ""],
            ["Dòng chuyển khoản", t.SoDong || 0, ""], ["Đã khớp", t.SoKhop || 0, ""], ["Chưa khớp", t.SoChua || 0, t.SoChua ? "is-warn" : ""], ["Bỏ qua", t.SoBoQua || 0, ""]
        ].map(function (x) { return '<div class="' + x[2] + '"><small>' + x[0] + "</small><b>" + x[1] + "</b></div>"; }).join("") +
            (t.SoNguoiNguonKhac ? '<div><small>Từ nguồn khác (đồng bộ Drive…)</small><b>' + t.SoNguoiNguonKhac + "</b></div>" : "");
        st.khoa = !!t.NgayKhoa;
        var kn = $("#clKhoaNhan"); kn.hidden = !st.khoa; $("span", kn).textContent = st.khoa ? "Đã khoá " + new Date(t.NgayKhoa).toLocaleDateString("vi-VN") + (t.NguoiKhoa ? " · " + t.NguoiKhoa : "") : "";
        var nk = $("#clKhoa"); nk.innerHTML = st.khoa ? '<i class="fas fa-lock-open"></i> Mở khoá' : '<i class="fas fa-lock"></i> Khoá tháng';
        $("#clChon").disabled = st.khoa;
        var dem = { CHUA: t.SoChua || 0, KHOP: t.SoKhop || 0, BOQUA: t.SoBoQua || 0, FILE: ((st.du && st.du.Files) || []).length, CANHBAO: demCanh() };
        $$("#clTabs button").forEach(function (b) { $("b", b).textContent = dem[b.getAttribute("data-tab")] || 0; b.classList.toggle("is-on", b.getAttribute("data-tab") === st.tab); });
    }
    function demCanh() { var c = st.canh; if (!c) return "…"; return (c.NghiViec || []).length + (c.LechLoai || []).length + (c.GioKhongChi || []).length + (c.RosterThieu || []).length + (c.RosterKhongChi || []).length; }
    function anStk(s) { s = String(s || ""); return s.length > 4 ? "•••" + s.slice(-4) : s; }

    function veDong() {
        var dong = ((st.du && st.du.Dong) || []).filter(function (x) { return x.TrangThai === st.tab; });
        if (!dong.length) return '<div class="cl-trong"><i class="fas ' + (st.tab === "CHUA" ? "fa-check-circle" : "fa-inbox") + '"></i><div>' + (st.tab === "CHUA" ? "Không còn dòng nào chưa khớp." : "Chưa có dòng nào.") + "</div></div>";
        var CACH = { stk: "số TK", ten: "họ tên", ma: "mã NS", user: "tài khoản", tay: "gán tay" };
        return '<table class="cl-bang cl-dong"><thead><tr><th>Tên trên chứng từ</th><th class="so">Số tiền</th><th>Nội dung</th><th>Nhân sự trong hệ thống</th><th></th></tr></thead><tbody>' +
            dong.map(function (x) {
                var ns = x.NhanSuId
                    ? '<span class="cl-ns"><i class="fas fa-user-check"></i><span><b>' + E(x.HoTenHeThong) + '</b><small>' + [x.MaNhanSu, LOAI[x.LoaiNhanVienId] || "chưa có loại", x.IsActived === false ? "đã nghỉ" : "", "khớp theo " + (CACH[x.CachKhop] || x.CachKhop || "")].filter(Boolean).map(E).join(" · ") + "</small></span></span>"
                    : '<span class="cl-ns is-chua"><i class="fas fa-user-slash"></i><span>Chưa gán nhân sự</span></span>';
                var nut = st.khoa ? "" : x.TrangThai === "CHUA"
                    ? '<div class="cl-gan-o"><i class="fas fa-search"></i><input class="cl-gan" list="clDsNs" placeholder="Gõ tên hoặc mã NS để gán" data-id="' + x.Id + '" aria-label="Chọn nhân sự để gán"></div>' +
                      '<button type="button" class="btn btn-primary" data-gan="' + x.Id + '"><i class="fas fa-link"></i> Gán</button><button type="button" class="btn btn-light" data-bo="' + x.Id + '" title="Thời vụ / không theo dõi"><i class="fas fa-ban"></i> Bỏ qua</button>'
                    : '<button type="button" class="btn btn-light" data-huy="' + x.Id + '"><i class="fas fa-undo"></i> ' + (x.TrangThai === "BOQUA" ? "Khôi phục" : "Bỏ gán") + "</button>";
                return '<tr><td class="c-ten"><b>' + E(x.HoTen || "(không tên)") + '</b><small><i class="far fa-file-alt"></i> ' + E(x.TenFile) + " · dòng " + E(x.Dong) + (x.SoTaiKhoan ? ' · <span class="cl-stk"><i class="far fa-credit-card"></i> ' + E(anStk(x.SoTaiKhoan)) + "</span>" : "") + "</small></td>" +
                    '<td class="c-tien so">' + TIEN(x.SoTien) + ' <span>đ</span></td><td class="c-nd">' + E(x.NoiDung || "") + '</td><td class="c-ns">' + ns + '</td><td class="c-nut"><div class="cl-nut">' + nut + "</div></td></tr>";
            }).join("") + "</tbody></table>";
    }
    function veFile() {
        var f = (st.du && st.du.Files) || [];
        if (!f.length) return '<div class="cl-trong">Tháng này chưa nhập file nào.</div>';
        return '<table class="cl-bang"><thead><tr><th>File</th><th class="so">Dòng</th><th class="so">Đã khớp</th><th class="so">Tổng tiền</th><th>Nhập lúc</th><th></th></tr></thead><tbody>' +
            f.map(function (x) {
                return '<tr><td data-n="File"><b>' + E(x.TenFile) + '</b></td><td class="so" data-n="Dòng">' + x.SoDong + '</td><td class="so" data-n="Đã khớp">' + x.SoKhop + '</td><td class="so" data-n="Tổng tiền">' + TIEN(x.TongTien) +
                    '</td><td data-n="Nhập lúc">' + E(new Date(x.NgayNhap).toLocaleString("vi-VN")) + " · " + E(x.NguoiNhap || "") + "</td><td>" + (st.khoa ? "" : '<div class="cl-nut"><button type="button" class="btn btn-light" data-xoalo="' + E(x.TenFile) + '"><i class="fas fa-trash"></i> Xoá lô</button></div>') + "</td></tr>";
            }).join("") + "</tbody></table>";
    }
    function veCanh() {
        var c = st.canh;
        if (!c) return '<div class="cl-trong">Đang kiểm tra…</div>';
        if (!c.CoDuLieu) return '<div class="cl-trong">Tháng này chưa có danh sách người được trả lương — nhập file chuyển khoản trước.</div>';
        function bang(ds, cot, nut) {
            if (!ds || !ds.length) return '<p class="cl-muted">Không có.</p>';
            return '<table class="cl-bang"><tbody>' + ds.map(function (x) { return "<tr>" + cot(x) + '<td><div class="cl-nut">' + (nut ? nut(x) : "") + "</div></td></tr>"; }).join("") + "</tbody></table>";
        }
        var h = "";
        h += '<div class="cl-nhom"><h3>Có giờ công nhưng không có khoản chi</h3><p>Những người này đang bị loại khỏi thống kê giờ công. Kiểm tra: tài khoản thử, người ngoài công ty, hay được trả qua kênh khác (khi đó nhập thêm file chi).</p>' +
            bang(c.GioKhongChi, function (x) { return '<td data-n="Nhân sự"><b>' + E(x.HoTen) + '</b> <span class="cl-muted">' + E(x.UserName) + '</span></td><td class="so" data-n="Giờ công">' + E(x.SoGioCong) + " giờ</td>"; }) + "</div>";
        h += '<div class="cl-nhom"><h3>Đang làm nhưng đã 2 tháng không được chi</h3><p>Gợi ý chuyển «Nghỉ việc» và ghi ngày kết thúc hợp đồng là ngày cuối tháng được chi cuối cùng (roster các tháng trước vẫn giữ người này). Có nhật ký, phục hồi được.</p>' +
            bang(c.NghiViec, function (x) { var k = x.KyCuoi - 1; return '<td data-n="Nhân sự"><b>' + E(x.HoTen) + '</b> <span class="cl-muted">' + E(LOAI[x.LoaiNhanVienId] || "") + '</span></td><td data-n="Lần chi cuối">Chi lần cuối T' + (k % 12 + 1) + "/" + Math.floor(k / 12) + "</td>"; },
                function (x) { return st.khoa ? "" : '<button type="button" class="btn btn-warning" data-nghi="' + x.NhanSuId + '" data-ngay="' + E(String(x.NgayCuoiDeXuat || "").slice(0, 10)) + '" data-ten="' + E(x.HoTen) + '">Chuyển Nghỉ việc</button>'; }) + "</div>";
        h += '<div class="cl-nhom"><h3>Loại nhân viên lệch với cách chi</h3><p>Chứng từ ghi «tiền công» (CTV) nhưng hồ sơ là nhân viên chính thức / thử việc / chưa có loại.</p>' +
            bang(c.LechLoai, function (x) { return '<td data-n="Nhân sự"><b>' + E(x.HoTen) + '</b> <span class="cl-muted">' + E(LOAI[x.LoaiNhanVienId] || "chưa có loại") + '</span></td><td data-n="Nội dung">' + E(x.NoiDung) + "</td>"; },
                function (x) { return st.khoa ? "" : '<select class="cl-gan" data-loai="' + x.NhanSuId + '" style="min-width:0"><option value="3">Cộng tác viên</option><option value="7">Lương theo ngày</option><option value="8">Khoán theo tháng</option></select><button type="button" class="btn btn-primary" data-doiloai="' + x.NhanSuId + '" data-ten="' + E(x.HoTen) + '">Đổi loại</button>'; }) + "</div>";
        h += '<div class="cl-nhom"><h3>Roster bảng lương lệch với danh sách đã chi</h3><p>Roster tháng ' + st.thang + "/" + st.nam + ": " + (c.SoRoster == null ? "không đọc được" : c.SoRoster + " người") + ".</p>" +
            "<p><b>Nhân viên đã được chi nhưng không có trong roster</b></p>" + bang(c.RosterThieu, function (x) { return '<td data-n="Nhân sự"><b>' + E(x.HoTen) + "</b></td>"; }) +
            "<p><b>Có trong roster nhưng không có khoản chi</b></p>" + bang(c.RosterKhongChi, function (x) { return '<td data-n="Nhân sự"><b>' + E(x.HoTen) + "</b></td>"; }) + "</div>";
        return h;
    }
    function ve() {
        kpi();
        var nd = $("#clNoiDung");
        nd.innerHTML = st.tab === "FILE" ? veFile() : st.tab === "CANHBAO" ? veCanh() : veDong();
    }

    function tai() {
        $("#clNoiDung").innerHTML = '<div class="cl-trong">Đang tải…</div>';
        st.canh = null;
        return goi("danh-sach", { Nam: st.nam, Thang: st.thang }).then(function (r) {
            st.du = r; ve();
            goi("canh-bao", { Nam: st.nam, Thang: st.thang }).then(function (c) { st.canh = c; ve(); }, function () { st.canh = { CoDuLieu: false }; ve(); });
        }, function (e) { $("#clNoiDung").innerHTML = '<div class="cl-trong">' + E(e.message) + "</div>"; });
    }
    function napNs() {
        return goi("nhan-su", {}).then(function (ds) {
            st.ns = ds || []; st.nsTheoNhan = {};
            $("#clDsNs").innerHTML = st.ns.map(function (x) {
                var nhan = x.HoTen + (x.MaNhanSu ? " · " + x.MaNhanSu : "") + (x.IsActived === false ? " · đã nghỉ" : "");
                st.nsTheoNhan[nhan] = x.Id; return '<option value="' + E(nhan) + '"></option>';
            }).join("");
        }, function () { });
    }

    function batSuKien() {
        var nay = new Date(); nay.setMonth(nay.getMonth() - 1);
        var q = new URLSearchParams(location.search);
        st.nam = +q.get("nam") || nay.getFullYear(); st.thang = +q.get("thang") || nay.getMonth() + 1;
        var sn = $("#clNam"), sth = $("#clThang");
        for (var y = new Date().getFullYear() + 1; y >= 2024; y--) sn.insertAdjacentHTML("beforeend", "<option" + (y === st.nam ? " selected" : "") + ">" + y + "</option>");
        for (var m = 1; m <= 12; m++) sth.insertAdjacentHTML("beforeend", '<option value="' + m + '"' + (m === st.thang ? " selected" : "") + ">Tháng " + m + "</option>");
        sn.onchange = sth.onchange = function () { st.nam = +sn.value; st.thang = +sth.value; $("#clXem").innerHTML = ""; st.tep = []; tai(); };
        $("#clTai").onclick = tai;
        $("#clChon").onclick = function () { $("#clFile").click(); };
        $("#clFile").onchange = function () { var f = Array.prototype.slice.call(this.files || []); this.value = ""; if (f.length) xemTruoc(f); };
        var vung = $("#clVung");
        vung.addEventListener("dragover", function (e) { e.preventDefault(); vung.classList.add("is-keo"); });
        vung.addEventListener("dragleave", function () { vung.classList.remove("is-keo"); });
        vung.addEventListener("drop", function (e) { e.preventDefault(); vung.classList.remove("is-keo"); var f = Array.prototype.slice.call(e.dataTransfer.files || []); if (f.length) xemTruoc(f); });
        $("#clKhoa").onclick = function () {
            var mo = st.khoa;
            hoi((mo ? "Mở khoá" : "Khoá") + " tháng " + st.thang + "/" + st.nam + "?" + (mo ? "" : " Sau khi khoá không nhập/gán/xoá được nữa."), function () {
                goi("khoa", { Nam: st.nam, Thang: st.thang, Khoa: !mo }).then(function () { bao(true, mo ? "Đã mở khoá" : "Đã khoá tháng"); tai(); }, function (e) { bao(false, e.message); });
            });
        };
        $("#clTabs").onclick = function (e) { var b = e.target.closest("button[data-tab]"); if (!b) return; st.tab = b.getAttribute("data-tab"); ve(); };
        $("#clNoiDung").addEventListener("click", function (e) {
            var b = e.target.closest("button"); if (!b) return;
            var id;
            if ((id = b.getAttribute("data-gan"))) {
                var o = $('input[data-id="' + id + '"]'), ns = o && st.nsTheoNhan[o.value];
                if (!ns) return bao(false, "Chọn nhân sự trong danh sách gợi ý.");
                b.disabled = true; goi("gan", { Id: id, NhanSuId: ns }).then(function () { bao(true, "Đã gán"); tai(); }, function (x) { b.disabled = false; bao(false, x.message); });
            } else if ((id = b.getAttribute("data-bo"))) {
                b.disabled = true; goi("gan", { Id: id, BoQua: true }).then(tai, function (x) { b.disabled = false; bao(false, x.message); });
            } else if ((id = b.getAttribute("data-huy"))) {
                b.disabled = true; goi("gan", { Id: id }).then(tai, function (x) { b.disabled = false; bao(false, x.message); });
            } else if ((id = b.getAttribute("data-xoalo"))) {
                hoi("Xoá lô «" + id + "» khỏi tháng " + st.thang + "/" + st.nam + "? Danh sách người được trả lương sẽ tính lại.", function () {
                    goi("xoa-lo", { Nam: st.nam, Thang: st.thang, TenFile: id }).then(function () { bao(true, "Đã xoá lô"); tai(); }, function (x) { bao(false, x.message); });
                });
            } else if ((id = b.getAttribute("data-nghi"))) {
                var ngay = b.getAttribute("data-ngay"), ten = b.getAttribute("data-ten");
                hoi("Chuyển «" + ten + "» sang Nghỉ việc, ngày kết thúc hợp đồng " + ngay.split("-").reverse().join("/") + "? (có nhật ký, phục hồi được)", function () {
                    var nguon = "Màn Chi lương tháng " + st.thang + "/" + st.nam + ": 2 tháng liền không được chi";
                    goi("ap-dung", { NhanSuId: id, Truong: "NgayKetThucHopDong", GiaTri: ngay, Nguon: nguon })
                        .then(function () { return goi("ap-dung", { NhanSuId: id, Truong: "IsActived", GiaTri: "0", Nguon: nguon }); })
                        .then(function () { bao(true, "Đã chuyển Nghỉ việc"); tai(); }, function (x) { bao(false, x.message); });
                });
            } else if ((id = b.getAttribute("data-doiloai"))) {
                var sel = $('select[data-loai="' + id + '"]'), v = sel ? sel.value : "3";
                hoi("Đổi loại nhân viên của «" + b.getAttribute("data-ten") + "» thành «" + LOAI[v] + "»? (có nhật ký, phục hồi được)", function () {
                    goi("ap-dung", { NhanSuId: id, Truong: "LoaiNhanVienId", GiaTri: v, Nguon: "Màn Chi lương tháng " + st.thang + "/" + st.nam + ": chứng từ ghi tiền công" })
                        .then(function () { bao(true, "Đã đổi loại"); tai(); }, function (x) { bao(false, x.message); });
                });
            }
        });
    }

    function batDau() { if (!$("#clTrang")) return; batSuKien(); napNs(); tai(); }
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", batDau); else batDau();
    w.SBChiLuong = { docTep: docTep, tachSheet: tachSheet };
})(window, document);

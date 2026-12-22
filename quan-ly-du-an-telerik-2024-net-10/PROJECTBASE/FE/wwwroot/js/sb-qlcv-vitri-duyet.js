/* =====================================================================================================
   Phase 22 (30/11/2026) — Quản lý công việc (PopupDetail):
   (A) Vị trí chọn nhanh khi lưu: 🏢 Công ty · 🦺 Hiện trường · 🏠 Nhà · 📍 Hiện tại
       - Công ty / Hiện trường / Nhà: toạ độ lấy sẵn từ máy chủ (1 lần gọi, nhớ 10 phút cho cả cửa sổ) → lưu NGAY, không đo GPS.
       - Chỉ khi chọn "Hiện tại" mới đo GPS (nhanh 3 giây, chính xác cao khi cần) — hết cảnh chờ 8 giây mỗi lần.
       - Lựa chọn được nhớ theo máy (localStorage) → lần sau mở popup là đúng nơi thường làm.
       - Chưa có: Công ty → CEO/quản trị đặt bằng vị trí hiện tại; Nhà → đặt bằng vị trí hiện tại; Hiện trường → mở Chấm công hiện trường.
   (B) Người duyệt hoàn thành việc chính: hiện ở chân popup (mặc định quản lý trực tiếp / trưởng phòng), đổi được.
       Duyệt hoàn thành → MỘT hộp: xác nhận + giờ công của người duyệt (gợi ý sẵn) → lưu việc chính Hoàn thành rồi tự ghi
       việc con "Duyệt hoàn thành: …" (giờ của người duyệt, chờ Duyệt giờ công như mọi giờ khác).
   ===================================================================================================== */
(function (w, $) {
    if (!$ || w.SBQV) return;
    var HAN = 10 * 60 * 1000, KHOA = "qlcv_vitri_loai";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var LOAI = [["KHACHHANG", "Khách hàng", "handshake"], ["DUAN", "Dự án", "project-diagram"], ["CONGTY", "Công ty (máy chấm công)", "building"], ["HIENTRUONG", "Nơi chấm công hôm nay", "fingerprint"], ["NHA", "Nhà", "home"], ["LINK", "Link Google Maps", "map-marked-alt"], ["HIENTAI", "Vị trí hiện tại", "location-arrow"]];   // LINK: 01/12/2026 dán link Google Maps
    function top() { try { return w.top.__sbQV || (w.top.__sbQV = {}); } catch (e) { return w.__sbQV || (w.__sbQV = {}); } }
    function nho(k, v) { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch (e) { } return null; }
    // 01/12/2026: popup công việc chỉ 3 lựa chọn — Công ty (hôm nay chấm công tại MÁY → vị trí công ty, nơi đặt máy),
    // Nơi chấm công hôm nay (chấm công hiện trường, toạ độ trên Quản lý chấm công), Vị trí hiện tại (GPS thiết bị). Dữ liệu: sp_VITRI_GoiY.
    var CHO_CHON = ["CONGTY", "HIENTRUONG", "HIENTAI"];
    var st = { goiY: null, quanTri: false, chon: null, cv: null, duyet: null, choGhiGio: null, $o: null, duAn: "" };

    // Gợi ý nhớ 10 phút theo từng dự án (khách hàng + dự án của dự án đang chọn; công ty/hiện trường/nhà dùng chung)
    function taiGoiY(lamMoi) {
        var t = top(), k = st.duAn || "-"; t.theo = t.theo || {};
        var c = t.theo[k];
        if (!lamMoi && c && Date.now() - c.luc < HAN && (!t.luc || c.luc >= t.luc)) return $.Deferred().resolve(c.d).promise();
        return $.ajax({ url: "/QuanLyCongViec/ViTriGoiY", data: st.duAn ? { duAnId: st.duAn } : {}, dataType: "json", cache: false, global: false }).then(function (r) {
            if (!r || !r.IsSuccess) return c ? c.d : null;
            t.theo[k] = { d: r.Data, luc: Date.now() }; t.goiY = r.Data; return r.Data;
        }, function () { return c ? c.d : null; });
    }
    function diem(loai) {
        // 01/12/2026: vị trí theo link Google Maps dán vào (chỉ cho lần lưu này, không lưu thành mặc định)
        if (loai === "LINK") return st.link ? { Loai: "LINK", Ten: "Theo link Google Maps", MoTa: st.link.lat.toFixed(5) + ", " + st.link.lon.toFixed(5), LAT: st.link.lat, LON: st.link.lon, CoSan: true } : null;
        return ((st.goiY && st.goiY.DiaDiem) || []).filter(function (x) { return x.Loai === loai; })[0] || null;
    }
    function coSan(loai) { var d = diem(loai); return loai === "HIENTAI" || !!(d && d.CoSan && d.LAT != null); }
    // MẶC ĐỊNH (user chốt 30/11/2026): 1) chấm công hiện trường HÔM NAY → 2) vị trí công ty → 3) vị trí hiện tại (đo GPS).
    // Khách hàng / Dự án / Nhà vẫn là lựa chọn bấm tay, không tự chọn.
    // 01/12/2026 (người dùng chốt lại): 1) nơi chấm công HÔM NAY → 2) vị trí HIỆN TẠI của thiết bị (đo GPS). KHÔNG tự chọn Công ty.
    function macDinh() {
        if (coSan("HIENTRUONG")) return "HIENTRUONG";
        if (coSan("CONGTY")) return "CONGTY";
        return "HIENTAI";
    }
    // Hàng chọn vị trí (30/11/2026 — dễ nhìn, bấm nhanh): "Lưu tại" + tên nơi đang chọn; nút màu theo loại, ✓ đang chọn,
    // chấm xanh = đã có toạ độ (xếp trước), viền nét đứt "+ đặt" = chưa có; ★ = hệ thống gợi ý.
    function ve() {
        if (!st.$o) return;
        var goiY = macDinh();
        // 01/12/2026: chỉ 3 lựa chọn (CHO_CHON); bỏ Nhà/Dự án/Khách hàng/Link
        var ds = LOAI.filter(function (x) { return CHO_CHON.indexOf(x[0]) >= 0; })
            .map(function (x, i) { return { x: x, co: coSan(x[0]), i: i }; })
            .sort(function (a, b) { return (b.co - a.co) || (a.i - b.i); });
        var dc = st.chon && diem(st.chon), ten = st.chon === "HIENTAI" ? "Vị trí hiện tại của thiết bị" : st.chon === "HIENTRUONG" && coSan(st.chon) ? "Nơi chấm công hôm nay" : dc && coSan(st.chon) ? (dc.Ten || "") : "";
        var moTa = st.chon === "HIENTAI" ? "đo khi bấm Lưu" : dc && dc.MoTa ? dc.MoTa : "";
        st.$o.html("<span class='qvd-nhan'><i class='fas fa-map-marker-alt'></i>Lưu tại</span>" +
            "<span class='qvd-ds'>" + ds.map(function (o) {
                var x = o.x, d = diem(x[0]), co = o.co, on = st.chon === x[0];
                var tip = x[0] === "HIENTAI" ? "Đo vị trí hiện tại của thiết bị" : !co && d && d.MoTa && (x[0] === "CONGTY" || x[0] === "HIENTRUONG") ? d.MoTa + (x[0] === "HIENTRUONG" ? " — bấm để chấm công hiện trường" : "") : co ? (d.Ten || x[1]) + (d.MoTa ? " — " + d.MoTa : "") : x[0] === "CONGTY" ? "Chưa có vị trí công ty — bấm để đặt bằng vị trí hiện tại (mọi người dùng chung)" : x[0] === "NHA" ? "Chưa có vị trí nhà — bấm để đặt bằng vị trí hiện tại" : x[0] === "HIENTRUONG" ? "Hôm nay chưa chấm công — bấm để chấm công tại chỗ (lấy vị trí nơi chấm công)" : x[0] === "LINK" ? "Dán link Google Maps (Chia sẻ › Sao chép đường liên kết) hoặc toạ độ để lưu đúng vị trí" : "Chưa có toạ độ " + (x[0] === "DUAN" ? "dự án" : "khách hàng") + " — bấm để mở Danh mục › Vị trí bản đồ";
                return "<button type='button' class='qvd-chip qvd-" + x[0].toLowerCase() + (on ? " is-on" : "") + (co ? " is-co" : " is-thieu") + "' data-qv='" + x[0] + "' aria-pressed='" + on + "' title='" + E(tip) + "'>" +
                    "<i class='fas fa-" + (on ? "check" : x[2]) + "'></i><span>" + x[1] + "</span>" +
                    (co ? (x[0] !== "HIENTAI" ? "<i class='qvd-cham' aria-hidden='true'></i>" : "") : "<em>" + (x[0] === "CONGTY" ? (d && /^Đã chấm công/i.test(d.MoTa || "") ? "chưa có vị trí" : "chưa chấm công") : x[0] === "HIENTRUONG" ? "+ chấm công" : "+ đặt") + "</em>") +
                    (!on && goiY === x[0] && co ? "<sup title='Gợi ý'>★</sup>" : "") + "</button>";
            }).join("") + "</span>" +
            (ten ? "<span class='qvd-dang' title='" + E(ten + (moTa ? " — " + moTa : "")) + "'><b>" + E(ten) + "</b>" + (moTa ? " <small>· " + E(moTa) + "</small>" : "") + "</span>" : "") +
            // 01/12/2026: vị trí dùng chung (Công ty) / của tôi (Nhà) — ai cũng cập nhật được bằng vị trí hiện tại, người khác dùng ngay
            (st.chon === "NHA" && coSan(st.chon) ? " <a href='javascript:void(0)' class='qvd-capnhat' data-qv-capnhat='" + st.chon + "' title='Cập nhật vị trí " + (st.chon === "CONGTY" ? "công ty (dùng chung cho mọi người)" : "nhà của bạn") + " bằng vị trí hiện tại'><i class='fas fa-crosshairs'></i> cập nhật</a>" : "") +
            // 01/12/2026: mở Danh mục › Vị trí bản đồ (nhóm Công ty / đơn vị) để cập nhật vị trí các đơn vị/công ty bằng bản đồ, link Google Maps, địa chỉ
            (st.chon === "CONGTY" ? " <a href='/QuanLyCongViec/ViTriBanDo?loai=CONGTY' target='_blank' class='qvd-capnhat' title='Cập nhật vị trí các đơn vị / công ty (bản đồ, link Google Maps, địa chỉ)'><i class='fas fa-building'></i> vị trí đơn vị</a>" : ""));
    }
    function doGps() {
        // dùng bộ lấy vị trí sẵn có của PopupDetail (nhớ 10 phút, nhanh trước, chính xác sau)
        if (typeof w.qlcvLayViTri === "function") return w.qlcvLayViTri(8000);
        return new Promise(function (ok) { if (!navigator.geolocation) return ok({ lat: null, lon: null }); navigator.geolocation.getCurrentPosition(function (p) { ok({ lat: p.coords.latitude, lon: p.coords.longitude }); }, function () { ok({ lat: null, lon: null }); }, { enableHighAccuracy: true, timeout: 8000, maximumAge: HAN }); });
    }
    function datTuHienTai(loai, ten) {
        var tb = loai === "CONGTY" ? (coSan("CONGTY") ? "Cập nhật vị trí CÔNG TY bằng vị trí hiện tại của bạn?<br/><small>Thay vị trí đang dùng chung" + (diem("CONGTY") && diem("CONGTY").MoTa ? " (" + E(diem("CONGTY").MoTa) + ")" : "") + ". Mọi người trong đơn vị dùng ngay khi chọn 🏢 Công ty.</small>" : "Đặt vị trí CÔNG TY bằng vị trí hiện tại của bạn?<br/><small>Mọi người trong đơn vị sẽ dùng vị trí này khi chọn 🏢 Công ty.</small>") : "Đặt vị trí NHÀ của bạn bằng vị trí hiện tại?<br/><small>Chỉ bạn dùng; đổi lại được bất cứ lúc nào (bấm «cập nhật»).</small>";
        var lam = function () {
            if (typeof showLoadingElement === "function") showLoadingElement(true, "modalLoading");
            doGps().then(function (v) {
                if (!v || v.lat == null) { if (typeof showLoadingElement === "function") showLoadingElement(false, "modalLoading"); return showErrorNotify("Chưa lấy được vị trí hiện tại — hãy cho phép định vị rồi thử lại."); }
                $.ajax({ url: "/QuanLyCongViec/ViTriLuu", type: "POST", dataType: "json", global: false, data: { loai: loai, lat: v.lat.toFixed(8), lon: v.lon.toFixed(8), ten: ten || "" } }).done(function (r) {
                    if (!r || !r.IsSuccess) return showErrorNotify((r && r.Message) || "Không lưu được vị trí.");
                    var t = top(); t.luc = Date.now(); st.quanTri = !!r.Data.LaQuanTri; taiGoiY(true).then(function (g) { if (g) st.goiY = g; chon(loai); }); showSuccessNotify("Đã lưu vị trí " + (loai === "CONGTY" ? "công ty" : "nhà") + ".");
                }).fail(function () { showErrorNotify("Không lưu được vị trí."); })
                  .always(function () { if (typeof showLoadingElement === "function") showLoadingElement(false, "modalLoading"); });
            });
        };
        if (w.xoFunc && xoFunc.confirmDialogYesNo) xoFunc.confirmDialogYesNo(tb, "Vị trí mặc định", lam, "Đặt vị trí", "Huỷ"); else if (confirm(tb.replace(/<[^>]+>/g, " "))) lam();
    }
    function chon(loai) {
        st.chon = loai; nho(KHOA, loai); ve();
        if (loai === "HIENTAI") doGps();   // đo trước trong nền để lúc bấm Lưu là có ngay
    }
    function bam(loai, e) {
        // 01/12/2026: Link Google Maps — chưa có hoặc bấm lại khi đang chọn → mở hộp dán link
        if (loai === "LINK") {
            if (coSan("LINK") && st.chon !== "LINK") { st.tuChon = true; return chon("LINK"); }
            if (!w.sbHoiLinkBanDo) return showErrorNotify("Chưa tải được công cụ đọc link, hãy tải lại trang.");
            return w.sbHoiLinkBanDo("Lưu công việc tại vị trí theo link Google Maps").done(function (t) { st.link = t; st.tuChon = true; chon("LINK"); showSuccessNotify("Đã đặt vị trí theo link: " + t.lat.toFixed(5) + ", " + t.lon.toFixed(5)); });
        }
        if (loai === "HIENTAI" || (coSan(loai) && !(e && e.shiftKey))) { st.tuChon = true; return chon(loai); }
        if (loai === "KHACHHANG" || loai === "DUAN") { w.open("/QuanLyCongViec/ViTriBanDo", "_blank"); return showSuccessNotify("Đặt toạ độ ở trang Vị trí bản đồ, quay lại popup sẽ tự cập nhật.", 6000); }
        if (loai === "HIENTRUONG") { w.open("/ChamCongTaiHienTruong/Index", "_blank"); return showSuccessNotify("Chấm công hiện trường xong, quay lại bấm «Nơi chấm công» (tự cập nhật sau vài giây).", 6000), setTimeout(function () { taiGoiY(true).then(function (g) { if (g) { st.goiY = g; ve(); } }); }, 15000); }
        // 01/12/2026: Công ty chỉ dùng được khi hôm nay đã chấm công tại máy công ty và đơn vị đã có vị trí (nơi đặt máy)
        if (loai === "CONGTY") {
            var dct = diem("CONGTY") || {};
            if (dct.LAT == null && /^Đã chấm công/i.test(dct.MoTa || "")) { w.open("/QuanLyCongViec/ViTriBanDo?loai=CONGTY", "_blank"); return showErrorNotify((dct.MoTa || "Đơn vị chưa có vị trí công ty") + ". Đặt vị trí nơi đặt máy chấm công rồi quay lại popup.", 7000); }
            return showErrorNotify((dct.MoTa || "Hôm nay chưa chấm công") + " — chọn «Nơi chấm công hôm nay» hoặc «Vị trí hiện tại».", 6000);
        }
        if (loai === "NHA") datTuHienTai(loai);
    }

    // ----- (B) người duyệt hoàn thành -----
    function veDuyet() {
        var $d = $("#qlcvDuyetHt"); if (!$d.length) return; var d = st.duyet;
        if (!d) return $d.empty();
        var ten = d.TenNguoiDuyet || "(chưa xác định — sẽ là CEO)", ng = d.Nguon === "CHON" ? "đã chọn" : d.Nguon === "MACDINH" ? "mặc định" : "";
        $d.html("<i class='fas fa-user-check'></i> <span>Duyệt HT:</span> <b title='Người duyệt hoàn thành công việc chính'>" + E(ten) + "</b>" + (ng ? " <small>· " + ng + "</small>" : "") +
            (d.NgayDuyet ? " <small class='qvd-da'>· đã duyệt " + kendo.toString(kendo.parseDate(d.NgayDuyet), "dd/MM HH:mm") + (d.SoGioDuyet != null ? ", " + d.SoGioDuyet + " giờ" : "") + "</small>" : "") +
            (st.cv.coTheDoi ? " <a href='javascript:void(0)' data-qvd-doi title='Đổi người duyệt hoàn thành'>đổi</a>" : ""));
    }
    function doiNguoiDuyet() {
        var nguon = $("#NguoiKiemTraId").data("kendoDropDownList") || $("#NguoiThucHienId").data("kendoDropDownList");
        var ds = nguon ? nguon.dataSource.data().toJSON() : [];
        var tf = nguon ? nguon.options.dataTextField || "Text" : "Text", vf = nguon ? nguon.options.dataValueField || "Value" : "Value";
        var $w = $("<div class='qvd-doi'><p class='mb-2'>Người duyệt hoàn thành (khác Người thực hiện). Để trống = theo mặc định (quản lý trực tiếp → trưởng phòng).</p><input style='width:100%'/><div class='text-right mt-3'><button type='button' class='btn btn-light mr-2' data-x>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Lưu</button></div></div>").appendTo("body");
        var dd = $w.find("input").kendoDropDownList({ dataSource: ds, dataTextField: tf, dataValueField: vf, filter: "contains", optionLabel: "— Theo mặc định —", value: st.duyet && st.duyet.Nguon === "CHON" ? st.duyet.NguoiDuyetId : "" }).data("kendoDropDownList");
        var win = $w.kendoWindow({ title: "Đổi người duyệt hoàn thành", modal: true, width: 440, close: function () { setTimeout(function () { win.destroy(); $w.remove(); }, 0); } }).data("kendoWindow").center().open();
        $w.on("click", "[data-x]", function () { win.close(); }).on("click", "[data-ok]", function () {
            $.ajax({ url: "/QuanLyCongViec/DuyetHtGan", type: "POST", dataType: "json", global: false, data: { congViecId: st.cv.id, nguoiDuyetId: dd.value() || null } }).done(function (r) {
                if (!r || !r.IsSuccess) return showErrorNotify((r && r.Message) || "Không đổi được người duyệt.");
                st.duyet = r.Data; veDuyet(); win.close(); showSuccessNotify("Đã cập nhật người duyệt hoàn thành.");
            });
        });
    }
    /* 11/12/2026: hộp «Xác nhận duyệt hoàn thành» dùng chung (hộp duyệt, Xử lý công việc, xử lý trên dòng):
       hỏi xác nhận lại + sửa ngày hoàn thành từng việc (gợi ý ngày thực tế đã báo, không có → hôm nay; không sau hôm nay).
       items: [{ Id, TenCongViec, TenNguoiThucHien, DuKienDenNgay, ThucTeDenNgay, NgayTao }] → tiep({ Id: "yyyy-MM-dd" }); huy() khi đóng không xác nhận */
    w.sbXacNhanHT = function (items, tiep, huy) {
        var daOk = false;
        function isoNgay(d) { return kendo.toString(d, "yyyy-MM-dd"); }
        var ids = items.map(function (x) { return x.Id; });
        var homNay = new Date(new Date().setHours(0, 0, 0, 0)), dong = items.map(function (x) {
            var tt = x.ThucTeDenNgay && kendo.parseDate(x.ThucTeDenNgay), han = x.DuKienDenNgay && kendo.parseDate(x.DuKienDenNgay), tao = x.NgayTao && kendo.parseDate(x.NgayTao);
            if (tt) tt = new Date(tt.getFullYear(), tt.getMonth(), tt.getDate());
            if (han) han = new Date(han.getFullYear(), han.getMonth(), han.getDate());
            if (tao) tao = new Date(tao.getFullYear(), tao.getMonth(), tao.getDate());
            var hanTinh = han && tao && tao > han ? tao : han;
            return { x: x, mac: tt && tt <= homNay ? tt : homNay, han: han, hanTinh: hanTinh, nhapTre: !!(han && tao && tao > han) };
        });
        var $w = $("<div class='qvd-xnht'><p class='mb-2'>Xác nhận <b>hoàn thành</b> " + (ids.length > 1 ? ids.length + " công việc" : "công việc") + " dưới đây? Kiểm tra lại <b>ngày hoàn thành</b> — trễ hạn trong điểm KPI tính theo ngày này.</p>" +
            "<div style='max-height:50vh;overflow:auto'><table class='table table-sm mb-2'><thead><tr><th>Công việc</th><th>Hạn</th><th style='min-width:150px'>Ngày hoàn thành</th></tr></thead><tbody>" +
            dong.map(function (d, i) {
                return "<tr data-i='" + i + "'><td>" + E(d.x.TenCongViec || "") + "<div class='small text-muted'>" + E(d.x.TenNguoiThucHien || "") + "</div></td><td class='text-nowrap'>" + (d.han ? kendo.toString(d.han, "dd/MM/yyyy") : "—") +
                    (d.nhapTre ? "<div class='small text-warning' title='Hạn nhập trước ngày tạo việc: tính hạn theo ngày tạo, không trừ điểm trễ hạn'>nhập trễ · tính từ " + kendo.toString(d.hanTinh, "dd/MM") + "</div>" : "") + "</td>" +
                    "<td><input type='date' class='form-control form-control-sm' value='" + isoNgay(d.mac) + "' max='" + isoNgay(homNay) + "' data-ngay/><div class='small' data-tre></div></td></tr>";
            }).join("") + "</tbody></table></div>" +
            "<div class='text-right'><button type='button' class='btn btn-light mr-2' data-x>Huỷ</button><button type='button' class='btn btn-success' data-ok><i class='fas fa-check-circle mr-1'></i>Xác nhận hoàn thành</button></div></div>").appendTo("body");
        var win = $w.kendoWindow({ title: "Xác nhận duyệt hoàn thành", modal: true, width: 620, close: function () { if (!daOk && huy) huy(); setTimeout(function () { win.destroy(); $w.remove(); }, 0); } }).data("kendoWindow").center().open();
        function docNgay($tr) { var v = $tr.find("[data-ngay]").val(); return v ? kendo.parseDate(v, "yyyy-MM-dd") : null; }
        function veTre() {
            $w.find("tr[data-i]").each(function () {
                var d = dong[+this.getAttribute("data-i")], n = docNgay($(this)), t = n && d.hanTinh ? Math.round((n - d.hanTinh) / 864e5) : null;
                $(this).find("[data-tre]").attr("class", "small " + (t > 0 ? "text-danger" : "text-success")).text(t == null ? "" : t > 0 ? "trễ " + t + " ngày" : "đúng hạn");
            });
        }
        veTre();
        $w.on("change input", "[data-ngay]", veTre).on("click", "[data-x]", function () { win.close(); })
          .on("click", "[data-ok]", function () {
              var loi = null, kq = {};
              $w.find("tr[data-i]").each(function () { var d = dong[+this.getAttribute("data-i")], n = docNgay($(this)); if (!n) loi = "Chọn ngày hoàn thành cho «" + (d.x.TenCongViec || "") + "»."; else if (n > homNay) loi = "Ngày hoàn thành không được sau hôm nay."; else kq[d.x.Id] = isoNgay(n); });
              if (loi) return showErrorNotify(E(loi));
              daOk = true; win.close(); tiep(kq);
          });
    };
    /* 11/12/2026: trưởng phòng / người duyệt / quản lý (hoặc ceo) ĐIỀU CHỈNH NGÀY HOÀN THÀNH việc đã hoàn thành — chỉ ngày, lý do bắt buộc,
       tháng chưa chi lương / điểm KPI chưa chốt (máy chủ kiểm: sp_QCV_SuaNgayHoanThanh). opts: { ten, xong(kq) } */
    function suaNgayGoi(d) { return $.ajax({ url: "/QuanLyCongViec/SuaNgayHT", type: "POST", dataType: "json", global: false, data: d }); }
    w.sbSuaNgayHTKiem = function (id) { return suaNgayGoi({ congViecId: id, chiKiem: true }).then(function (r) { return r && r.IsSuccess ? (r.Data || {}) : {}; }, function () { return {}; }); };
    w.sbSuaNgayHT = function (id, opts) {
        opts = opts || {};
        w.sbSuaNgayHTKiem(id).then(function (k) {
            if (!k.DuocSua) return showErrorNotify(E(k.LyDoKhoa || (k.CoQuyen === false ? "Chỉ trưởng phòng / người duyệt / quản lý của người thực hiện mới điều chỉnh ngày hoàn thành." : "Không điều chỉnh được ngày hoàn thành.")));
            var homNay = new Date(new Date().setHours(0, 0, 0, 0)), cu = k.NgayHoanThanh && kendo.parseDate(k.NgayHoanThanh), iso = function (d) { return kendo.toString(d, "yyyy-MM-dd"); };
            var $w = $("<div class='qvd-duyet'><p class='mb-2'>Điều chỉnh <b>ngày hoàn thành</b>" + (opts.ten ? " của <b>" + E(opts.ten) + "</b>" : "") + ". Chỉ đổi ngày hoàn thành, không đổi gì khác; điểm KPI cập nhật ở lần tính điểm tháng tiếp theo.</p>" +
                "<label class='mb-1'>Ngày hoàn thành" + (cu ? " <small class='text-muted'>(hiện tại " + kendo.toString(cu, "dd/MM/yyyy") + ")</small>" : "") + "</label>" +
                "<input type='date' class='form-control mb-2' data-ng value='" + iso(cu || homNay) + "' max='" + iso(homNay) + "'/>" +
                "<label class='mb-1'>Lý do <span class='text-danger'>*</span></label><textarea class='form-control mb-3' rows='2' maxlength='500' data-ly placeholder='Vd: nhân viên báo hoàn thành ngày … nhưng duyệt muộn'></textarea>" +
                "<div class='text-right'><button type='button' class='btn btn-light mr-2' data-x>Huỷ</button><button type='button' class='btn btn-primary' data-ok><i class='fas fa-calendar-check mr-1'></i>Lưu ngày hoàn thành</button></div></div>").appendTo("body");
            var win = $w.kendoWindow({ title: "Điều chỉnh ngày hoàn thành", modal: true, width: 460, close: function () { setTimeout(function () { win.destroy(); $w.remove(); }, 0); } }).data("kendoWindow").center().open();
            setTimeout(function () { $w.find("[data-ly]").trigger("focus"); }, 50);
            $w.on("click", "[data-x]", function () { win.close(); }).on("click", "[data-ok]", function () {
                var v = $w.find("[data-ng]").val(), ly = $.trim($w.find("[data-ly]").val() || ""), n = v && kendo.parseDate(v, "yyyy-MM-dd");
                if (!n) return showErrorNotify("Chọn ngày hoàn thành hợp lệ (không sau hôm nay)."); if (n > homNay) return showErrorNotify("Ngày hoàn thành không được sau hôm nay."); if (!ly) return showErrorNotify("Nhập lý do điều chỉnh.");
                var $b = $(this).prop("disabled", true);
                suaNgayGoi({ congViecId: id, ngay: iso(n), lyDo: ly }).done(function (r) {
                    if (!r || !r.IsSuccess) { $b.prop("disabled", false); return showErrorNotify(E((r && r.Message) || "Không lưu được.")); }
                    win.close(); showSuccessNotify(E((r.Data && r.Data.ThongBao) || "Đã điều chỉnh ngày hoàn thành."));
                    try { $(document).trigger("sb:qlcvDaLuu", [{ id: id }]); } catch (e) { }
                    if (opts.xong) opts.xong(r.Data);
                }).fail(function () { $b.prop("disabled", false); showErrorNotify("Mất kết nối, thử lại."); });
            });
        });
    };
    // 11/12/2026: ô «Ngày hoàn thành» trong hộp duyệt hoàn thành của popup — gợi ý ngày thực tế đã báo (không có → hôm nay), không sau hôm nay;
    // xác nhận thì ghi vào ô «Thời gian thực tế đến ngày» (#ThucTeDenNgay) của form rồi mới lưu. Trễ hạn KPI tính theo ngày này.
    function ngayHtKhoi() {
        var homNay = new Date(new Date().setHours(0, 0, 0, 0)), $tt = $("#frmQuanLyCongViec [name='ThucTeDenNgay']"), goc = $tt.attr("data-original-datetime"), g = goc && kendo.parseDate(goc);
        if (g) g = new Date(g.getFullYear(), g.getMonth(), g.getDate());
        var $dk = $("#frmQuanLyCongViec [name='DuKienDenNgay']"), wdk = $dk.data("kendoDatePicker") || $dk.data("kendoDateTimePicker"), han = wdk ? wdk.value() : ($dk.val() && kendo.parseDate($dk.val()));
        if (han) han = new Date(han.getFullYear(), han.getMonth(), han.getDate());
        var mac = g && g <= homNay ? g : homNay, iso = function (d) { return kendo.toString(d, "yyyy-MM-dd"); };
        return {
            html: "<label class='mb-1'>Ngày hoàn thành" + (han ? " <small class='text-muted'>(hạn " + kendo.toString(han, "dd/MM/yyyy") + ")</small>" : "") + "</label>" +
                "<input type='date' class='form-control mb-1' data-nht value='" + iso(mac) + "' max='" + iso(homNay) + "'/><div class='small mb-2' data-nht-tre></div>",
            gan: function ($w) {
                function ve() { var v = $w.find("[data-nht]").val(), n = v && kendo.parseDate(v, "yyyy-MM-dd"), t = n && han ? Math.round((n - han) / 864e5) : null;
                    $w.find("[data-nht-tre]").attr("class", "small mb-2 " + (t > 0 ? "text-danger" : "text-success")).text(t == null ? "" : t > 0 ? "Trễ " + t + " ngày so với hạn (việc nhập trễ — hạn trước ngày tạo — không bị trừ phần nhập lùi)." : "Đúng hạn."); }
                $w.on("change input", "[data-nht]", ve); ve();
            },
            luu: function ($w) {
                var v = $w.find("[data-nht]").val(), n = v && kendo.parseDate(v, "yyyy-MM-dd");
                if (!n) { showErrorNotify("Chọn ngày hoàn thành hợp lệ (không sau hôm nay)."); return false; }
                if (n > homNay) { showErrorNotify("Ngày hoàn thành không được sau hôm nay."); return false; }
                var wtt = $tt.data("kendoDatePicker") || $tt.data("kendoDateTimePicker"); if (wtt) { wtt.value(n); wtt.trigger("change"); } else $tt.val(iso(n)).trigger("change");
                return true;
            }
        };
    }
    // 11/12/2026: duyệt hoàn thành khi KHÔNG ghi giờ người duyệt (quản lý khác / ceo…) — hỏi xác nhận lại + ngày hoàn thành
    function xacNhanHT(o, tiep) {
        var nk = ngayHtKhoi();
        var $w = $("<div class='qvd-duyet'><p class='mb-2'>Xác nhận <b>hoàn thành</b> công việc: <b>" + E(o.ten || "") + "</b>" + (o.ghiChu ? "<br/><small>" + o.ghiChu + "</small>" : "") + "</p>" + nk.html +
            "<div class='text-right mt-2'><button type='button' class='btn btn-light mr-2' data-x>Huỷ</button><button type='button' class='btn btn-success' data-ok><i class='fas fa-check-circle mr-1'></i>Xác nhận hoàn thành</button></div></div>").appendTo("body");
        var win = $w.kendoWindow({ title: "Xác nhận duyệt hoàn thành", modal: true, width: 460, close: function () { setTimeout(function () { win.destroy(); $w.remove(); }, 0); } }).data("kendoWindow").center().open();
        nk.gan($w);
        $w.on("click", "[data-x]", function () { win.close(); }).on("click", "[data-ok]", function () { if (!nk.luu($w)) return; win.close(); tiep(); });
    }
    // Hộp duyệt hoàn thành = xác nhận + giờ công người duyệt (thay hộp "Bạn có chắc…")
    function hoiGioDuyet(o, tiep) {
        var nk = ngayHtKhoi();
        var d = st.duyet || {}, goiY = d.SoGioDuyet != null ? d.SoGioDuyet : (d.GioDeXuat != null ? d.GioDeXuat : 0.25);
        var conLai = d.GioConLai != null ? Number(d.GioConLai) + (d.SoGioDuyet != null ? 0 : 0) : null, toiDa = conLai != null ? Math.min(24, conLai) : 24;
        var $w = $("<div class='qvd-duyet'><p class='mb-2'>Duyệt <b>hoàn thành</b> công việc: <b>" + E(o.ten || "") + "</b>" + (o.ghiChu ? "<br/><small>" + o.ghiChu + "</small>" : "") + "</p>" +
            "<label class='mb-1'>Giờ công của <b>chính bạn</b> — người duyệt hoàn thành</label><div class='qvd-gio'>" + [0.25, 0.5, 1, 2].map(function (g) { return "<button type='button' class='btn btn-light btn-sm' data-g='" + g + "'" + (g > toiDa ? " disabled title='Vượt giờ khoán còn lại'" : "") + ">" + String(g).replace(".", ",") + " giờ</button>"; }).join("") + "<input type='number' min='0' max='" + toiDa + "' step='0.25' class='form-control' style='width:110px' value='" + Math.min(goiY, toiDa) + "' aria-label='Số giờ'/></div>" +
            (d.GioKhoan != null ? "<div class='mb-1" + (toiDa <= 0 ? " text-danger" : "") + "'><small>Giờ khoán việc chính: <b>" + String(d.GioKhoan).replace(".", ",") + "</b> · đã dùng " + String(d.GioDaDung || 0).replace(".", ",") + " · <b>còn " + String(conLai).replace(".", ",") + " giờ</b> — giờ của bạn nằm trong phần còn lại, không được vượt.</small></div>" : "") +
            "<small class='text-muted d-block mb-2'>Gợi ý " + String(d.GioDeXuat != null ? d.GioDeXuat : 0.25).replace(".", ",") + " giờ (≈10% tổng " + String(d.TongGioChiTiet || 0).replace(".", ",") + " giờ chi tiết). Nhập 0 nếu không ghi giờ. Ghi là <b>công của bạn</b> (người duyệt hoàn thành), không cộng cho người thực hiện; vào việc con «Duyệt hoàn thành» và chờ Duyệt giờ công.</small>" +
            "<input type='text' class='form-control mb-3' maxlength='500' placeholder='Nội dung (tuỳ chọn): kiểm tra kết quả, nghiệm thu…' data-nd/>" + nk.html +
            "<div class='text-right'><button type='button' class='btn btn-light mr-2' data-x>Huỷ</button><button type='button' class='btn btn-success' data-ok><i class='fas fa-check-circle mr-1'></i>Duyệt hoàn thành</button></div></div>").appendTo("body");
        var win = $w.kendoWindow({ title: "Duyệt hoàn thành", modal: true, width: 480, close: function () { setTimeout(function () { win.destroy(); $w.remove(); }, 0); } }).data("kendoWindow").center().open();
        nk.gan($w); var $g = $w.find("input[type=number]"); setTimeout(function () { $g.trigger("focus").trigger("select"); }, 50);
        $w.on("click", "[data-g]", function () { $g.val(this.getAttribute("data-g")); })
          .on("keydown", "input", function (e) { if (e.key === "Enter") { e.preventDefault(); $w.find("[data-ok]").trigger("click"); } })
          .on("click", "[data-x]", function () { win.close(); })
          .on("click", "[data-ok]", function () {
              var g = Number(String($g.val()).replace(",", ".")); if (!(g >= 0 && g <= 24)) return showErrorNotify("Số giờ phải từ 0 đến 24.");
              if (g > toiDa) return showErrorNotify("Giờ của bạn vượt giờ khoán còn lại của việc chính (còn " + String(toiDa).replace(".", ",") + " giờ).");
              if (!nk.luu($w)) return;
              st.choGhiGio = { cv: st.cv.id, gio: g, nd: $.trim($w.find("[data-nd]").val() || "") }; win.close(); tiep();
          });
    }
    function sauKhiLuu(pos) {
        var c = st.choGhiGio; st.choGhiGio = null; if (!c || !c.cv) return;
        $.ajax({ url: "/QuanLyCongViec/DuyetHtGhiGio", type: "POST", dataType: "json", global: false,
            data: { congViecId: c.cv, soGio: c.gio, noiDung: c.nd, lat: pos && pos.lat != null ? Number(pos.lat).toFixed(8) : "", lon: pos && pos.lon != null ? Number(pos.lon).toFixed(8) : "" } })
          .done(function (r) { if (r && r.IsSuccess) { if (c.gio > 0) showSuccessNotify("Đã ghi " + String(c.gio).replace(".", ",") + " giờ duyệt hoàn thành cho bạn."); } else showErrorNotify("Đã duyệt hoàn thành nhưng chưa ghi được giờ duyệt: " + ((r && r.Message) || "lỗi")); })
          .fail(function () { showErrorNotify("Đã duyệt hoàn thành nhưng chưa ghi được giờ duyệt — thử lại ở Duyệt giờ công."); });
    }

    w.SBQV = {
        /* o: { congViecId, isEdit, coTheDoi } */
        khoiTao: function (o) {
            st.cv = { id: o.congViecId, coTheDoi: !!o.coTheDoi }; st.duyet = null; st.choGhiGio = null; st.tuChon = false; st.link = null;
            st.$o = $("#qlcvViTriChon"); st.goiY = top().goiY || null; st.tao = !o.isEdit; st.chon = nho(KHOA) || "HIENTAI"; if (CHO_CHON.indexOf(st.chon) < 0) st.chon = "HIENTAI"; ve();   // 01/12/2026: chỉ giữ lựa chọn đã nhớ nếu là Hiện tại / Nơi chấm công
            st.$o.off("click.qv").on("click.qv", "[data-qv]", function (e) { bam(this.getAttribute("data-qv"), e); })
                .on("click.qv", "[data-qv-capnhat]", function () { datTuHienTai(this.getAttribute("data-qv-capnhat")); });
            function duAnDangChon() { var dd = $("#DuAnId").data("kendoDropDownList") || $("#DuAnId").data("kendoComboBox"); return String((dd ? dd.value() : $("#DuAnId").val()) || ""); }
            function napTheoDuAn(lamMoi) {
                st.duAn = duAnDangChon();
                return taiGoiY(lamMoi).then(function (g) {
                    if (g) { st.goiY = g; st.quanTri = !!g.LaQuanTri; }
                    // người dùng đã tự chọn và nơi đó vẫn dùng được → giữ; không thì theo mặc định (hiện trường → công ty → hiện tại)
                    if (!(st.tuChon && coSan(st.chon))) st.chon = macDinh();
                    ve(); if (st.chon === "HIENTAI") doGps();
                });
            }
            napTheoDuAn(true);   // 01/12/2026: luôn hỏi lại máy chủ khi mở popup — vừa chấm công là có ngay «Công ty» / «Nơi chấm công»
            // đổi dự án → gợi ý khách hàng/dự án của dự án mới và tự chọn luôn
            $(document).off("change.sbqv").on("change.sbqv", "#DuAnId", function () { napTheoDuAn(); });
            setTimeout(function () { var dd = $("#DuAnId").data("kendoDropDownList") || $("#DuAnId").data("kendoComboBox"); if (dd) dd.bind("change", function () { napTheoDuAn(); }); }, 800);
            // quay lại từ trang Vị trí bản đồ → tải lại gợi ý
            $(w).off("focus.sbqv").on("focus.sbqv", function () { if ($("#qlcvViTriChon").length) napTheoDuAn(true); else $(w).off("focus.sbqv"); });
            if (o.isEdit && o.congViecId) {
                $("#qlcvDuyetHt").off("click.qv").on("click.qv", "[data-qvd-doi]", doiNguoiDuyet);
                $.ajax({ url: "/QuanLyCongViec/DuyetHtLay", data: { congViecId: o.congViecId }, dataType: "json", cache: false, global: false }).done(function (r) { if (r && r.IsSuccess) { st.duyet = r.Data; veDuyet(); } }).always(nutSuaNgay);
                // 11/12/2026: việc đã hoàn thành — trưởng phòng / người duyệt thấy «sửa ngày HT» (chỉ khi máy chủ cho phép)
                function nutSuaNgay() {
                    if (!o.daXong) return;
                    w.sbSuaNgayHTKiem(o.congViecId).then(function (k) {
                        if (!k.DuocSua) return; var $d = $("#qlcvDuyetHt"); if (!$d.length || $d.find("[data-qvd-ngayht]").length) return;
                        $d.append(" <a href='javascript:void(0)' data-qvd-ngayht title='Điều chỉnh ngày hoàn thành (chỉ ngày, tháng chưa chi lương)'><i class='far fa-calendar-alt'></i> sửa ngày HT</a>");
                        // 11/12/2026: khối «Duyệt HT» ở chân popup bị ẩn khi popup hẹp (PopupDetail.cuoi.css) → thêm nút cạnh chip ngày thực tế trong thân popup
                        var $c = $("#frmQuanLyCongViec .st-time-tomtat .st-chip.is-tt").first();
                        if ($c.length && !$c.siblings("[data-qvd-ngayht]").length) $c.after("<button type='button' class='st-chip qvd-ngayht-chip' data-qvd-ngayht title='Điều chỉnh ngày hoàn thành (chỉ ngày, tháng chưa chi lương)'><i class='far fa-calendar-alt' aria-hidden='true'></i> Sửa ngày HT</button>");
                    });
                }
                $("#frmQuanLyCongViec").off("click.qvn").on("click.qvn", "[data-qvd-ngayht]", function (e) { e.preventDefault();
                    w.sbSuaNgayHT(o.congViecId, { ten: $.trim($("#frmQuanLyCongViec [name='TenCongViec']").val() || ""), xong: function (d) {
                        var $tt = $("#frmQuanLyCongViec [name='ThucTeDenNgay']"), wt = $tt.data("kendoDatePicker"), n = d && d.NgayMoi && kendo.parseDate(d.NgayMoi);
                        if (n) { if (wt) wt.value(n); $tt.attr("data-original-datetime", kendo.toString(n, "yyyy-MM-ddTHH:mm:ss")); var $b = $("#frmQuanLyCongViec .st-time-tomtat .st-chip.is-tt b").first(), t = $b.text(); if (/→/.test(t)) $b.text(t.replace(/→\s*[\d\/]+\s*$/, "→ " + kendo.toString(n, "dd/MM"))); } } });
                });
            }
        },
        /* Vị trí đã chọn sẵn (không cần GPS) — null khi chọn Hiện tại hoặc chưa có dữ liệu */
        viTriChon: function () {
            if (!st.chon || st.chon === "HIENTAI") return null; var d = diem(st.chon);
            return d && d.LAT != null ? { lat: Number(d.LAT), lon: Number(d.LON), loai: st.chon } : null;
        },
        coHopGio: function () { return !!(st.cv && st.cv.id && st.duyet && st.duyet.LaNguoiDuyet); },   // chỉ CHÍNH người duyệt HT mới ghi giờ duyệt
        hoiGioDuyet: hoiGioDuyet,
        xacNhanHT: xacNhanHT,   // 11/12/2026
        sauKhiLuu: sauKhiLuu
    };

    /* ===== HỘP DUYỆT (tab "Chờ tôi duyệt" của QLCV) — 3 ngăn, một kiểu thao tác, không mở chi tiết, không chờ GPS =====
       ① Duyệt mới: xác nhận việc mới giao (sp_QCV_DUYET_Moi — cùng quy tắc Update: quản lý/người duyệt ≠ người thực hiện).
       ② Duyệt hoàn thành: việc chính tôi là Người duyệt HT; ô "Giờ của bạn" = công của CHÍNH người duyệt (điền sẵn gợi ý).
       ③ Giờ việc bên trong: giờ công ở chi tiết công việc chờ duyệt — dùng đúng API của màn Duyệt giờ công (GetGioCong/LuuDuyetGioCong).
       Mỗi ngăn: tìm nhanh, chọn nhiều → duyệt hàng loạt, ✓ / ↩ ngay trên dòng, bấm tên để mở chi tiết khi cần. */
    function viTriNho() {
        var vt = w.SBQV.viTriChon && w.SBQV.viTriChon(); if (vt) return vt;
        try { var v = JSON.parse(localStorage.getItem("sb_vitri_nho") || "null"); if (v && v.lat != null && Date.now() - (v.luc || 0) < 30 * 60 * 1000) return v; } catch (e) { }
        return null;
    }
    function bangDuyet($o, moViec) {
        var NGAN = [["MOI", "Duyệt mới", "fa-clipboard-check", "Mới"], ["HT", "Việc chính · duyệt hoàn thành", "fa-flag-checkered", "Hoàn thành"], ["GIO", "Việc chi tiết · duyệt giờ", "fa-business-time", "Giờ chi tiết"], ["TEST", "Kiểm thử · lỗi", "fa-bug", "Test, lỗi"]];
        var kemCt = nho("qv_kemct") !== "0";   // duyệt việc chính kèm duyệt giờ các chi tiết đang chờ
        var du = { MOI: null, HT: null, GIO: null, TEST: null }, loi = {}, ngan = nho("qv_hopduyet") || "", tim = "", dangLam = false, toi = ($("#sbHoursTrigger").attr("data-sb-owner") || "").toLowerCase();
        function so(v) { return String(v == null ? "" : v).replace(".", ","); }
        function ngay(v, f) { var d = v && kendo.parseDate(v); return d ? kendo.toString(d, f || "dd/MM") : ""; }
        function iso(d) { return kendo.toString(d, "yyyy-MM-dd"); }
        function treHan(v) { var d = v && kendo.parseDate(v); return d && d < new Date(new Date().setHours(0, 0, 0, 0)); }
        function chuanT(t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
        function dsNgan(k) {
            var l = du[k] || [];
            if (k === "HT") l = l.filter(function (x) { return x.Nhom === "CHO"; });
            if (k === "GIO") l = l.filter(function (x) { return Number(x.DuyetGio || 0) === 0; });
            var t = chuanT(tim); if (t) l = l.filter(function (x) { return chuanT([x.TenCongViec, x.TenCongViecCon, x.TenDuAn, x.TenNguoiThucHien, x.HoTen].join(" ")).indexOf(t) >= 0; });
            return l;
        }
        function sanSang(k, x) { return k === "TEST" ? x.Buoc === "CHOTEST" : !x.ChuaSanSang; }
        function idCua(k, x) { return x.Id; }
        var COT = {
            MOI: ["Công việc", "Người thực hiện", "Kiểm tra", "Dự kiến", "Giờ DK"],
            HT: ["Công việc", "Người thực hiện", "Chi tiết", "Giờ", "Hạn", "Kiểm thử", "Giờ của bạn <i class='fas fa-info-circle text-muted' title='Giờ công ghi nhận cho chính lãnh đạo duyệt hoàn thành công việc này (không cộng cho người thực hiện)'></i>"],
            GIO: ["Ngày", "Người làm", "Công việc › chi tiết", "Giờ"],
            TEST: ["Công việc › test/lỗi", "Người thực hiện / sửa", "Người kiểm tra", "Tình trạng"]
        };
        function o(x, k) {
            if (k === "TEST") {
                var mau = x.Buoc === "CHOTEST" ? ["info", "fa-vial"] : x.Buoc === "DASUA" ? ["primary", "fa-share"] : ["warning", "fa-tools"];
                return ["<span class='qvd-loai " + (x.IsCoLoi ? "is-ct'>Lỗi" : "is-con'>Test") + "</span><a href='javascript:void(0)' data-mo='" + x.CongViecId + "'>" + E(x.TenCongViec) + "</a><div class='qvd-phu'>› " + E(x.TenTest || "") + (x.MoTa ? " — " + E(String(x.MoTa).replace(/<[^>]+>/g, " ").slice(0, 120)) : "") + "</div>",
                    E(x.TenNguoiSua || x.TenNguoiThucHien || ""), E(x.TenNguoiKiemTra || "—"),
                    "<span class='badge badge-pill badge-" + mau[0] + "'><i class='fas " + mau[1] + " mr-1'></i>" + E(x.TinhTrang || "") + "</span>" + (x.LanXuLy ? "<div class='qvd-phu'>lần " + x.LanXuLy + "</div>" : "") + (x.SoGioFix ? "<div class='qvd-phu'>fix " + so(x.SoGioFix) + " giờ</div>" : "")];
            }
            var nhan = k === "MOI" ? "<span class='qvd-loai is-moi'>Mới</span>" : k === "HT" ? "<button type='button' class='qvd-mo' data-mo-ct aria-expanded='false' title='Xem các việc chi tiết bên trong'><i class='fas fa-caret-right'></i></button><span class='qvd-loai is-chinh'>Chính</span>" : "<span class='qvd-loai is-ct'>Chi tiết</span>";
            var ten = nhan + "<a href='javascript:void(0)' data-mo='" + (k === "GIO" ? x.CongViecId : x.Id) + "'>" + E(x.TenCongViec) + "</a>";
            var phu = "<div class='qvd-phu'>" + E(x.TenDuAn || x.MaDuAn || "") + (x.Nguon === "CHON" ? " · bạn được chọn duyệt" : "") + "</div>" + (x.ChuaSanSang ? "<div class='qvd-ly'><i class='fas fa-exclamation-circle'></i> " + E(x.ChuaSanSang) + "</div>" : "");
            if (k === "MOI") return [ten + phu, E(x.TenNguoiThucHien || "—"), E(x.TenNguoiKiemTra || "—"), "<span class='" + (treHan(x.DuKienDenNgay) ? "text-danger" : "") + "'>" + ngay(x.DuKienTuNgay) + (x.DuKienDenNgay ? " → " + ngay(x.DuKienDenNgay) : "") + "</span>", so(x.GioCongDuKien || "")];
            if (k === "HT") return [ten + phu, E(x.TenNguoiThucHien || ""), (x.SoXong || 0) + "/" + (x.SoChiTiet || 0), so(x.TongGio || 0), "<span class='" + (treHan(x.DuKienDenNgay) ? "text-danger" : "") + "'>" + ngay(x.DuKienDenNgay) + "</span>",
                x.SoTest ? x.SoTestDat + "/" + x.SoTest + " đạt" + (x.SoLoiMo ? ", <span class='text-danger'>" + x.SoLoiMo + " lỗi</span>" : "") : "—",
                x.LaNguoiDuyet ? "<input type='number' class='form-control form-control-sm qvd-g' min='0' max='" + (x.GioConLai != null ? x.GioConLai : 24) + "' step='0.25' value='" + (x.GioDeXuat != null ? x.GioDeXuat : 0.25) + "' title='Giờ công ghi nhận cho chính lãnh đạo duyệt hoàn thành (bạn), nằm trong giờ khoán của việc — 0 = không ghi' aria-label='Giờ của bạn'/>" +
                    (x.GioKhoan != null ? "<div class='qvd-phu" + (Number(x.GioConLai) <= 0 ? " text-danger" : "") + "'>còn " + so(x.GioConLai) + " / khoán " + so(x.GioKhoan) + "</div>" : "<div class='qvd-phu'>chưa đặt khoán</div>")
                    : "<span class='qvd-phu' title='Bạn duyệt hộ — giờ duyệt chỉ ghi cho người duyệt hoàn thành của việc'>không ghi giờ</span>"];
            return [ngay(x.Ngay, "dd/MM/yy"), E(x.HoTen || x.UserName || ""), ten + "<div class='qvd-phu'>› " + E(x.TenCongViecCon || "") + (x.TenDuAn ? " · " + E(x.TenDuAn) : "") + "</div>", "<b>" + so(x.SoGioCong) + "</b>" + (x.IsOT ? " <span class='badge badge-warning'>OT</span>" : "")];
        }
        function veNgan() {
            var k = ngan, l = dsNgan(k), nut = { MOI: "Phê duyệt", HT: "Duyệt hoàn thành", GIO: "Duyệt giờ", TEST: "Xác nhận test đạt" }[k];
            var $b = $o.find(".qvd-noi");
            if (du[k] == null) return $b.html(loi[k] ? "<p class='text-danger m-3'>" + E(loi[k]) + "</p>" : "<p class='text-muted m-3'>Đang tải…</p>");
            var san = l.filter(function (x) { return sanSang(k, x); }).length, tongGio = k === "GIO" ? l.reduce(function (a, x) { return a + Number(x.SoGioCong || 0); }, 0) : 0;
            $b.html("<div class='qvd-thanh'><label class='mb-0'><input type='checkbox' class='qvd-ck-all'/> Chọn tất cả</label>" +
                "<small class='text-muted'>" + l.length + " mục" + (san < l.length ? " · " + san + " đủ điều kiện" : "") + (k === "GIO" ? " · " + so(Math.round(tongGio * 100) / 100) + " giờ" : "") + "</small>" +
                "<button type='button' class='btn btn-success btn-sm ml-auto' data-loat disabled><i class='fas fa-check-double mr-1'></i>" + nut + " các mục đã chọn</button>" +
                (k === "HT" || k === "GIO" ? "<button type='button' class='btn btn-light btn-sm' data-tra-loat disabled title='Trả lại các mục đã chọn'><i class='fas fa-undo mr-1'></i>Trả lại</button>" : "") +
                (k === "HT" ? "<div class='w-100 qvd-giai'><i class='fas fa-info-circle'></i> <b>Giờ của bạn</b> là giờ công ghi nhận cho <b>lãnh đạo duyệt hoàn thành</b> công việc này (chính bạn), <b>nằm trong giờ công khoán của việc chính và không được vượt phần còn lại</b>, không cộng cho người thực hiện và <b>không tạo việc con</b> (11/12: giờ duyệt tự tính theo giờ việc được duyệt). Chỉ hiện các việc đang chuyển xử lý (AssignTo) cho bạn.</div><label class='mb-0 w-100 qvd-phu'><input type='checkbox' data-kemct" + (kemCt ? " checked" : "") + "/> Khi duyệt việc chính, duyệt luôn giờ các việc chi tiết đang chờ (bấm ▸ để xem/duyệt từng chi tiết trước)</label>" : "") + "</div>" +
                (l.length ? "<div class='table-responsive'><table class='table table-sm table-hover mb-2'><thead><tr><th style='width:28px'></th>" + COT[k].map(function (c) { return "<th>" + c + "</th>"; }).join("") + "<th class='qvd-cot-thaotac'>Thao tác</th></tr></thead><tbody>" +
                    l.map(function (x) {
                        var ok = sanSang(k, x);
                        return "<tr data-id='" + idCua(k, x) + "'" + (ok ? "" : " class='qvd-chua'") + "><td><input type='checkbox' class='qvd-ck'" + (ok ? "" : " disabled") + " aria-label='Chọn'/></td><td>" + o(x, k).join("</td><td>") + "</td>" +
                            "<td class='qvd-cot-thaotac'><div class='btn-group btn-group-sm'>" + (k === "TEST" ? nutTest(x) : "<button type='button' class='btn btn-success' data-mot" + (ok ? "" : " disabled") + " title='" + nut + "' aria-label='" + nut + "'><i class='fas fa-check'></i></button>" +
                            (k !== "MOI" ? "<button type='button' class='btn btn-outline-secondary' data-tra title='Trả lại' aria-label='Trả lại'><i class='fas fa-undo'></i></button>" : "") +
                            "<button type='button' class='btn btn-outline-secondary' data-mo='" + (k === "GIO" ? x.CongViecId : x.Id) + "' title='Cập nhật công việc (mở PopupDetail)' aria-label='Cập nhật công việc'><i class='fas fa-pen'></i></button>") + "</div></td></tr>";
                    }).join("") + "</tbody></table></div>" : "<p class='text-muted my-4 text-center'><i class='far fa-smile mr-1'></i>Không còn mục nào chờ bạn " + nut.toLowerCase() + ".</p>") +
                (k === "HT" ? (function () { var da = (du.HT || []).filter(function (x) { return x.Nhom !== "CHO"; }); return da.length ? "<details class='mt-2'><summary>Đã duyệt hoàn thành 30 ngày (" + da.length + ")</summary><div class='qvd-da'>" + da.map(function (x) { return "<div class='qvd-da-dong'><div class='qvd-da-ten'><a href='javascript:void(0)' data-mo='" + x.Id + "'>" + E(x.TenCongViec) + "</a><div class='qvd-phu'>" + [E(x.TenNguoiThucHien || ""), "duyệt " + ngay(x.NgayDuyet, "dd/MM HH:mm"), x.ThucTeDenNgay ? "hoàn thành " + ngay(x.ThucTeDenNgay) : "", x.SoGioDuyet != null ? so(x.SoGioDuyet) + " giờ của bạn" : ""].filter(Boolean).join(" · ") + "</div></div><button type='button' class='btn btn-light btn-sm' data-sua-ngayht='" + x.Id + "' title='Điều chỉnh ngày hoàn thành (chỉ ngày, tháng chưa chi lương)'><i class='far fa-calendar-alt mr-1'></i>Ngày HT</button></div>"; }).join("") + "</div></details>" : ""; })() : "") +
                (k === "TEST" ? "<div class='mt-2 qvd-phu'>Theo đúng chuỗi xử lý test/lỗi của hệ thống: <b>Chờ test</b> → ✓ Đạt hoặc ✗ Trả lỗi về người sửa → <b>Bị trả lỗi</b> → 🛠 Cập nhật fix → ↗ Gửi test lại → <b>Chờ test lại</b>. Chỉ các việc đang chuyển xử lý (AssignTo) cho bạn; quyền từng bước theo quy tắc sẵn có (tester / người sửa / quản lý / CEO).</div>" : "") +
                (k === "GIO" ? "<div class='mt-2 qvd-phu'>Chỉ giờ chi tiết của các việc đang chuyển xử lý (AssignTo) cho bạn. <a href='/QuanLyCongViec/DuyetGioCong'>Mở màn Duyệt giờ công đầy đủ (theo tuần, theo dự án) ›</a></div>" : ""));
        }
        function ve() {
            if (!$o.find(".qvd-hop").length) $o.html("<div class='qvd-hop m-2'><div class='qvd-ngan' role='tablist'></div><div class='d-flex mb-2' style='gap:8px'><input type='search' class='form-control form-control-sm qvd-tim' placeholder='Tìm việc, người, dự án' style='max-width:300px'/><button type='button' class='btn btn-light btn-sm ml-auto' data-tai title='Tải lại'><i class='fas fa-sync-alt'></i></button></div><div class='qvd-noi'></div></div>");
            if (!ngan) ngan = NGAN.map(function (x) { return x[0]; }).filter(function (k) { return dsNgan(k).length; })[0] || "MOI";
            $o.find(".qvd-ngan").html(NGAN.map(function (x) {
                var n = du[x[0]] == null ? "…" : dsNgan(x[0]).length;
                // thanh ngăn kiểu tab: biểu tượng + tên ngắn (luôn hiện) + số; 0 = mờ, > 0 = chấm đỏ; tên đầy đủ ở tooltip
                return "<button type='button' role='tab' data-ngan='" + x[0] + "' aria-selected='" + (ngan === x[0]) + "' title='" + x[1] + "'><i class='fas " + x[2] + "' aria-hidden='true'></i><span class='qvd-ten'>" + x[3] + "</span><b class='" + (n === "…" ? "is-cho" : n ? "is-co" : "is-0") + "'>" + n + "</b></button>";
            }).join(""));
            veNgan();
            var timGoc = tim; tim = "";   // số trên tab = tổng thật, không theo ô tìm
            var tong = ["MOI", "HT", "GIO", "TEST"].reduce(function (a, k) { return a + (du[k] ? dsNgan(k).length : 0); }, 0);
            tim = timGoc;
            $(document).trigger("sb:qcvDuyetSo", [tong]);
        }
        function tai() {
            var den = new Date(), tu = new Date(); tu.setDate(tu.getDate() - 90);
            [["MOI", $.ajax({ url: "/QuanLyCongViec/DuyetMoiCuaToi", dataType: "json", cache: false, global: false })],
             ["HT", $.ajax({ url: "/QuanLyCongViec/DuyetHtCuaToi", dataType: "json", cache: false, global: false })],
             ["GIO", $.ajax({ url: "/QuanLyCongViec/DuyetGioCuaToi", dataType: "json", cache: false, global: false })],
             ["TEST", $.ajax({ url: "/QuanLyCongViec/DuyetTestCuaToi", dataType: "json", cache: false, global: false })]].forEach(function (p) {
                p[1].done(function (r) { if (r && r.IsSuccess) { du[p[0]] = r.Data || []; delete loi[p[0]]; } else { du[p[0]] = null; loi[p[0]] = (r && r.Message) || "Không tải được."; } })
                    .fail(function () { loi[p[0]] = "Không tải được."; }).always(ve);
            });
            ve();
        }
        function goi(k, ids, i, tra, lyDo) {
            var $tr = $o.find("tr[data-id='" + ids[i] + "']");
            if (k === "TEST") return xuLyTest(ids[i], tra ? "TRALOI" : "DAT", lyDo);
            if (k === "GIO") return $.ajax({ url: "/QuanLyCongViec/DuyetGioNhanh", type: "POST", dataType: "json", global: false, data: { ids: ids.join(","), duyet: tra ? 2 : 1, lyDo: lyDo || "" } });
            if (k === "MOI") return $.ajax({ url: "/QuanLyCongViec/DuyetMoi", type: "POST", dataType: "json", global: false, data: { congViecId: ids[i] } });
            if (tra) return $.ajax({ url: "/QuanLyCongViec/DuyetHtTraLai", type: "POST", dataType: "json", global: false, data: { congViecId: ids[i], lyDo: lyDo } });
            var g = Number(String($tr.find(".qvd-g").val()).replace(",", ".")); if (!(g >= 0 && g <= 24)) return $.Deferred().resolve({ IsSuccess: false, Message: "số giờ không hợp lệ" }).promise();
            var dongHt = (du.HT || []).filter(function (r) { return r.Id === ids[i]; })[0];
            if (dongHt && dongHt.GioConLai != null && g > Number(dongHt.GioConLai)) return $.Deferred().resolve({ IsSuccess: false, Message: "giờ của bạn (" + so(g) + ") vượt giờ khoán còn lại " + so(dongHt.GioConLai) + " / " + so(dongHt.GioKhoan) + " giờ" }).promise();
            var vt = viTriNho();
            if (kemCt) return duyetGioChiTiet(ids[i]).then(function () { return chinh(); }, function () { return chinh(); });
            return chinh();
            function chinh() { return $.ajax({ url: "/QuanLyCongViec/DuyetHtNhanh", type: "POST", dataType: "json", global: false, data: { congViecId: ids[i], soGio: g, lat: vt ? Number(vt.lat).toFixed(8) : "", lon: vt ? Number(vt.lon).toFixed(8) : "", ngayHT: ngayHT[ids[i]] || "" } }); }
        }
        // Test/lỗi: gọi SP một cửa → SP gốc; SP gốc trả {Status|Success, Message} → quy về {IsSuccess, Message}
        function xuLyTest(loiId, thaoTac, noiDung, soGio) {
            return $.ajax({ url: "/QuanLyCongViec/DuyetTestXuLy", type: "POST", dataType: "json", global: false, data: { loiId: loiId, thaoTac: thaoTac, noiDung: noiDung || "", soGio: soGio == null ? "" : soGio } })
                .then(function (r) { var d = r && r.Data; if (r && r.IsSuccess && d && (d.Status === false || d.Success === false)) return { IsSuccess: false, Message: d.Message }; return r; });
        }
        function nutTest(x) {
            var mo = "<button type='button' class='btn btn-outline-secondary' data-mo='" + x.CongViecId + "' title='Cập nhật công việc (mở PopupDetail)' aria-label='Cập nhật công việc'><i class='fas fa-pen'></i></button>";
            if (x.Buoc === "CHOTEST") return "<button type='button' class='btn btn-success' data-mot title='Test đạt' aria-label='Test đạt'><i class='fas fa-check'></i></button><button type='button' class='btn btn-outline-danger' data-test='TRALOI' title='Trả lỗi về người sửa' aria-label='Trả lỗi'><i class='fas fa-bug'></i></button>" + mo;
            if (x.Buoc === "CHOSUA") return "<button type='button' class='btn btn-warning' data-test='FIX' title='Đã sửa: cập nhật nội dung fix + giờ fix rồi gửi test lại' aria-label='Đã sửa'><i class='fas fa-tools'></i></button>" + mo;
            return "<button type='button' class='btn btn-primary' data-test='GUILAI' title='Gửi test lại' aria-label='Gửi test lại'><i class='fas fa-share'></i></button>" + mo;
        }
        function thaoTacTest($tr, tt) {
            var id = $tr.attr("data-id"), x = (du.TEST || []).filter(function (r) { return r.Id === id; })[0] || {};
            function xong(r) { if (!r || !r.IsSuccess) return showErrorNotify(E((r && r.Message) || "Không thực hiện được.")); showSuccessNotify(E((r.Data && r.Data.Message) || "Đã cập nhật.")); du.TEST = null; tai(); }
            if (tt === "GUILAI") return xuLyTest(id, "GUILAI").then(xong);
            if (tt === "TRALOI") return xoFunc.confirmDialogYesNo("Trả lỗi «" + E(x.TenTest) + "» về người sửa?<br/><small>Muốn mô tả lỗi chi tiết/ảnh chụp: mở công việc (bấm tên) → tab Kiểm thử.</small>", "Trả lỗi", function () { xuLyTest(id, "TRALOI").then(xong); });
            var $w = $("<div><p class='mb-2'>Cập nhật fix cho <b>" + E(x.TenTest) + "</b> rồi gửi test lại.</p><textarea class='form-control mb-2' rows='3' maxlength='4000' placeholder='Nội dung đã sửa'></textarea><label class='mb-1'>Số giờ sửa</label><input type='number' class='form-control mb-3' min='0' max='24' step='0.25' value='" + (x.SoGioFix || 0.5) + "' style='width:120px'/><div class='text-right'><button type='button' class='btn btn-light mr-2' data-x>Huỷ</button><button type='button' class='btn btn-primary' data-ok><i class='fas fa-share mr-1'></i>Lưu fix &amp; gửi test lại</button></div></div>").appendTo("body");
            var win = $w.kendoWindow({ title: "Đã sửa lỗi", modal: true, width: 480, close: function () { setTimeout(function () { win.destroy(); $w.remove(); }, 0); } }).data("kendoWindow").center().open();
            $w.on("click", "[data-x]", function () { win.close(); }).on("click", "[data-ok]", function () {
                var nd = $.trim($w.find("textarea").val()), g = Number(String($w.find("input").val()).replace(",", "."));
                if (!nd) return showErrorNotify("Nhập nội dung đã sửa."); if (!(g >= 0 && g <= 24)) return showErrorNotify("Số giờ sửa không hợp lệ.");
                win.close();
                xuLyTest(id, "FIX", nd, g).then(function (r) { if (!r || !r.IsSuccess) return xong(r); return xuLyTest(id, "GUILAI").then(xong); });
            });
        }
        // Chi tiết bên trong việc chính: tải 1 lần/việc (nhớ trong phiên mở hộp)
        var ctNho = {};
        function taiChiTiet(id, moi) {
            if (!moi && ctNho[id]) return $.Deferred().resolve(ctNho[id]).promise();
            return $.ajax({ url: "/QuanLyCongViec/DuyetChiTiet", data: { congViecId: id }, dataType: "json", cache: false, global: false }).then(function (r) { ctNho[id] = (r && r.IsSuccess && r.Data) || []; return ctNho[id]; });
        }
        // Duyệt giờ mọi chi tiết đang chờ của 1 việc chính — cùng API màn Duyệt giờ công
        function duyetGioChiTiet(id) {
            return taiChiTiet(id, true).then(function (l) {
                var ids = l.filter(function (x) { return x.Loai === "CHITIET" && x.ChoDuyetGio; }).map(function (x) { return x.Id; });
                if (!ids.length) return null;
                return $.ajax({ url: "/QuanLyCongViec/DuyetGioNhanh", type: "POST", dataType: "json", global: false, data: { ids: ids.join(","), duyet: 1, lyDo: "" } });
            });
        }
        function veChiTiet($tr, id) {
            var $c = $tr.next("tr.qvd-con"); if ($c.length) { $c.remove(); $tr.find("[data-mo-ct]").attr("aria-expanded", "false").find("i").attr("class", "fas fa-caret-right"); return; }
            $tr.find("[data-mo-ct]").attr("aria-expanded", "true").find("i").attr("class", "fas fa-caret-down");
            $c = $("<tr class='qvd-con'><td></td><td colspan='" + (COT.HT.length + 1) + "'><span class='text-muted'>Đang tải chi tiết…</span></td></tr>").insertAfter($tr);
            taiChiTiet(id, true).then(function (l) {
                var cho = l.filter(function (x) { return x.ChoDuyetGio; }).length;
                $c.children().eq(1).html(l.length ? "<table class='table table-sm mb-1 qvd-bang-con'><tbody>" + l.map(function (x) {
                    var tt = x.Loai === "TEST" ? E(x.TenTrangThai || "") + (x.TenNguoiThucHien ? " · KT: " + E(x.TenNguoiThucHien) : "") : x.Loai === "VIECCON" ? E(x.TenTrangThai || "") + (x.TenNguoiThucHien ? " · " + E(x.TenNguoiThucHien) : "") : (x.DuyetGio === 1 ? "<span class='badge badge-pill badge-success'><i class='fas fa-check mr-1'></i>Giờ đã duyệt</span>" : x.DuyetGio === 2 ? "<span class='badge badge-pill badge-danger'><i class='fas fa-undo mr-1'></i>Giờ bị trả lại</span>" : x.ChoDuyetGio ? "<span class='badge badge-pill badge-warning'><i class='fas fa-hourglass-half mr-1'></i>Giờ chờ duyệt</span>" : E(x.TenTrangThai || ""));
                    return "<tr data-ct='" + x.Id + "'><td style='width:84px'><span class='qvd-loai " + (x.Loai === "VIECCON" ? "is-con'>Việc con" : x.Loai === "TEST" ? "is-moi'>Test" : "is-ct'>Chi tiết") + "</span></td><td>" + (x.Loai === "VIECCON" ? "<a href='javascript:void(0)' data-mo='" + x.Id + "'>" + E(x.Ten) + "</a>" : E(x.Ten)) + (x.IsOT ? " <span class='badge badge-warning'>OT</span>" : "") + "</td><td style='width:70px' class='text-right'>" + so(x.SoGioCong || 0) + " giờ</td><td style='width:150px'>" + tt + "</td>" +
                        "<td class='qvd-cot-thaotac'>" + (x.ChoDuyetGio ? "<div class='btn-group btn-group-sm'><button type='button' class='btn btn-success' data-ct-duyet title='Duyệt giờ chi tiết này' aria-label='Duyệt giờ'><i class='fas fa-check'></i></button><button type='button' class='btn btn-outline-secondary' data-ct-tra title='Trả lại giờ' aria-label='Trả lại giờ'><i class='fas fa-undo'></i></button></div>" : "") + "</td></tr>";
                }).join("") + "</tbody></table>" + (cho > 1 ? "<button type='button' class='btn btn-outline-success btn-sm' data-ct-het><i class='fas fa-check-double mr-1'></i>Duyệt giờ " + cho + " chi tiết</button>" : "") : "<span class='text-muted'>Chưa có việc chi tiết.</span>");
            });
        }
        function luuGioCt($tr, ids, duyet, lyDo) {
            $.ajax({ url: "/QuanLyCongViec/DuyetGioNhanh", type: "POST", dataType: "json", global: false, data: { ids: ids.join(","), duyet: duyet, lyDo: lyDo || "" } }).done(function (r) {
                if (!r || !r.IsSuccess) return showErrorNotify((r && r.Message) || "Không lưu được.");
                if (r.Data && r.Data.ThongBao) showErrorNotify(E(r.Data.ThongBao));
                showSuccessNotify(duyet === 1 ? "Đã duyệt giờ " + ids.length + " chi tiết." : "Đã trả lại giờ."); var $cha = $tr.closest("tr.qvd-con").prev("tr"); $tr.closest("tr.qvd-con").remove(); veChiTiet($cha, $cha.attr("data-id"));
                du.GIO = null; tai();
            });
        }
        // 11/12/2026: duyệt hoàn thành → hỏi xác nhận lại + cho sửa ngày hoàn thành (trễ hạn KPI tính theo ngày này; nhập trễ: hạn tính = ngày tạo việc)
        var ngayHT = {};
        function hoiNgayHT(ids, tiep) { w.sbXacNhanHT(ids.map(function (id) { return (du.HT || []).filter(function (r) { return r.Id === id; })[0] || { Id: id }; }), tiep); }
        function chay(ids, tra, lyDo, daHoi) {
            if (dangLam || !ids.length) return;
            if (ngan === "HT" && !tra && !daHoi) return hoiNgayHT(ids, function (kq) { ngayHT = kq; chay(ids, tra, lyDo, true); });
            dangLam = true; var k = ngan, ok = 0, hong = [], $b = $o.find("[data-loat]").prop("disabled", true);
            function xong() {
                dangLam = false;
                if (ok) showSuccessNotify((tra ? "Đã trả lại " : "Đã duyệt ") + ok + " mục.");
                if (hong.length) showErrorNotify(hong.slice(0, 3).join("<br/>") + (hong.length > 3 ? "<br/>… và " + (hong.length - 3) + " mục khác" : ""));
                du[k] = null; tai();
            }
            if (k === "GIO") return goi(k, ids, 0, tra, lyDo).done(function (r) { if (r && r.IsSuccess) ok = ids.length; else hong.push(E((r && r.Message) || "lỗi")); }).fail(function () { hong.push("lỗi kết nối"); }).always(xong);
            (function tiep(i) {
                if (i >= ids.length) return xong();
                $b.html("<i class='fas fa-spinner fa-spin mr-1'></i>" + (i + 1) + "/" + ids.length);
                var ten = $o.find("tr[data-id='" + ids[i] + "'] [data-mo]").first().text();
                goi(k, ids, i, tra, lyDo).done(function (r) { if (r && r.IsSuccess) { ok++; $o.find("tr[data-id='" + ids[i] + "']").addClass("qvd-xong"); } else hong.push(E(ten) + ": " + E((r && r.Message) || "lỗi")); })
                    .fail(function () { hong.push(E(ten) + ": lỗi kết nối"); }).always(function () { tiep(i + 1); });
            })(0);
        }
        function hoiLyDo(ids) {
            var $w = $("<div><p class='mb-2'>Trả lại " + ids.length + " mục cho người làm. Lý do sẽ được gửi kèm (bắt buộc).</p><textarea class='form-control' rows='3' maxlength='1000' placeholder='Lý do trả lại'></textarea><div class='text-right mt-3'><button type='button' class='btn btn-light mr-2' data-x>Huỷ</button><button type='button' class='btn btn-warning' data-ok><i class='fas fa-undo mr-1'></i>Trả lại</button></div></div>").appendTo("body");
            var win = $w.kendoWindow({ title: "Trả lại", modal: true, width: 460, close: function () { setTimeout(function () { win.destroy(); $w.remove(); }, 0); } }).data("kendoWindow").center().open();
            setTimeout(function () { $w.find("textarea").trigger("focus"); }, 50);
            $w.on("click", "[data-x]", function () { win.close(); }).on("click", "[data-ok]", function () { var ly = $.trim($w.find("textarea").val()); if (!ly) return showErrorNotify("Nhập lý do trả lại."); win.close(); chay(ids, true, ly); });
        }
        function chon() { return $o.find(".qvd-ck:checked").closest("tr").map(function () { return this.getAttribute("data-id"); }).get(); }
        function capNut() { var n = chon().length; $o.find("[data-loat],[data-tra-loat]").prop("disabled", !n); }
        $o.on("click", "[data-ngan]", function () { ngan = this.getAttribute("data-ngan"); nho("qv_hopduyet", ngan); ve(); })
          .on("input", ".qvd-tim", function () { tim = this.value; veNgan(); })
          .on("click", "[data-tai]", function () { du = { MOI: null, HT: null, GIO: null, TEST: null }; tai(); })
          .on("click", "[data-mo]", function () { moViec(this.getAttribute("data-mo")); })
          .on("click", "[data-sua-ngayht]", function () { var id = this.getAttribute("data-sua-ngayht"), x = (du.HT || []).filter(function (r) { return r.Id === id; })[0] || {}; w.sbSuaNgayHT(id, { ten: x.TenCongViec }); })   // 11/12/2026
          .on("change", ".qvd-ck-all", function () { $o.find(".qvd-ck:not(:disabled)").prop("checked", this.checked); capNut(); })
          .on("change", ".qvd-ck", capNut)
          .on("click", "[data-loat]", function () { chay(chon(), false); })
          .on("click", "[data-tra-loat]", function () { hoiLyDo(chon()); })
          .on("click", "[data-mot]", function () { chay([$(this).closest("tr").attr("data-id")], false); })
          .on("click", "[data-tra]", function () { hoiLyDo([$(this).closest("tr").attr("data-id")]); })
          .on("click", "[data-test]", function () { thaoTacTest($(this).closest("tr"), this.getAttribute("data-test")); })
          .on("change", "[data-kemct]", function () { kemCt = this.checked; nho("qv_kemct", kemCt ? "1" : "0"); })
          .on("click", "[data-mo-ct]", function () { var $tr = $(this).closest("tr"); veChiTiet($tr, $tr.attr("data-id")); })
          .on("click", "[data-ct-duyet]", function () { var $tr = $(this).closest("tr"); luuGioCt($tr, [$tr.attr("data-ct")], 1); })
          .on("click", "[data-ct-het]", function () { var $con = $(this).closest("tr.qvd-con"), ids = $con.find("[data-ct-duyet]").closest("tr").map(function () { return this.getAttribute("data-ct"); }).get(); luuGioCt($con.find("tr[data-ct]").first(), ids, 1); })
          .on("click", "[data-ct-tra]", function () { var $tr = $(this).closest("tr"), ly = prompt("Lý do trả lại giờ chi tiết:"); if (ly && $.trim(ly)) luuGioCt($tr, [$tr.attr("data-ct")], 2, $.trim(ly)); })
          .on("keydown", ".qvd-g", function (e) { if (e.key === "Enter") { e.preventDefault(); $(this).closest("tr").find("[data-mot]").trigger("click"); } });
        tai();
        // 11/12/2026: mở chi tiết từ hộp duyệt rồi Lưu/Phê duyệt trong popup → tải lại hộp ngay (trước đây giữ dòng cũ → tưởng «vẫn chưa duyệt»).
        //   Hộp đã rời trang (tab khác nạp lại DOM) thì tự gỡ.
        $(document).off("sb:qlcvDaLuu.qvd").on("sb:qlcvDaLuu.qvd", function () {
            if (!$.contains(document, $o[0])) { $(document).off("sb:qlcvDaLuu.qvd"); return; }
            du = { MOI: null, HT: null, GIO: null, TEST: null }; tai();
        });
        return { taiLai: function () { du = { MOI: null, HT: null, GIO: null, TEST: null }; tai(); } };
    }
    w.SBQV.bangDuyet = bangDuyet;
})(window, window.jQuery);

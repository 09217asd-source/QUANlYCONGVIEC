/* 13/12/2026 — KHO HỒ SƠ DỰ ÁN (/HoSoDuAn/KhoHoSoDuAn) — Quản lý dự án › Hồ sơ dự án theo hình chủ dự án.
   Bố cục: đầu trang · thanh chọn dự án + chip lọc + «＋ Thêm hồ sơ ▾» · 3 cột: Danh mục hồ sơ (cây có số) | Danh sách hồ sơ | Xem trước tệp.
   Dữ liệu:
   - tệp: /QuanLyDuAn/TepTatCa?duAnId= (nguồn gom sẵn có, lọc quyền màn gốc, bỏ tệp ở thùng rác) — KHÔNG chép tệp;
   - thông tin lưu trữ / danh mục / lịch sử: POST /HoSoDuAn/KhoHsApi {Lenh, Json} (sp_DUAN_KhoHS);
   - thêm tệp: /Home/UploadFile (thư mục tạm) → POST /HoSoDuAn/KhoHsThem (ghi bảng Hồ sơ dự án sẵn có + thông tin lưu trữ).
   Tệp chưa phân loại tự xếp danh mục theo luật «TuXep» của danh mục (cấu hình được, mặc định theo nguồn: hợp đồng → Hợp đồng, phiếu chi / thu → Tài chính…).
   Xem trước dùng trình xem tệp chung sbXemTepDs (vao = khung phải); chia sẻ sbChiaSeTep; mở chức năng gốc sbTepMoGoc. */
(function ($) {
    "use strict";
    if (!$) return;
    var E = function (v) { return window.kendo ? kendo.htmlEncode(v == null ? "" : String(v)) : String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return "&#" + c.charCodeAt(0) + ";"; }); };
    var A = function (v) { return E(v).replace(/'/g, "&#39;"); };
    var BO = function (s) { return window.sbBoDau ? window.sbBoDau(String(s || "")).toLowerCase() : String(s || "").toLowerCase(); };
    // nguồn ảnh chấm công / CCCD là hồ sơ cá nhân, rất nhiều ảnh → không đưa vào kho hồ sơ dự án (vẫn xem ở Hồ sơ chung › Tất cả tệp)
    var BO_NGUON = { CHAMCONG: 1, CCCD: 1 };
    var NGUON = { VIEC: "Công việc", LOI: "Kiểm thử, lỗi", NOIDUNG: "Nội dung việc", TRAODOI: "Trao đổi", YEUCAU: "Yêu cầu", HOSO: "Hồ sơ dự án", VANBAN: "Văn bản", CHIPHI: "Chi phí", PHIEUCHI: "Phiếu chi", PHIEUTHU: "Phiếu thu", TAMUNG: "Tạm ứng", TTTAMUNG: "Thanh toán tạm ứng", DENGHI: "Đề nghị thanh toán", DEXUAT: "Đề xuất mua hàng", CHUNGTU: "Chứng từ", BAOCAO: "Báo cáo công tác", TAISAN: "Tài sản", BIEUMAU: "Biểu mẫu", THONGBAO: "Thông báo", KHO: "Kho tài liệu", KTDK: "Đính kèm", QDNS: "Quyết định", CHITRA: "Chứng từ lương" };
    var TT = { DADUYET: ["Đã duyệt", "fa-check-circle", "xong"], DUTHAO: ["Dự thảo", "fa-clock", "nhat"], DANGSOAN: ["Đang soạn", "fa-pen-nib", "cho"], HETHIEULUC: ["Hết hiệu lực", "fa-ban", "loi"] };
    var THOIGIAN = [["", "Thời gian: Tất cả"], ["7", "7 ngày qua"], ["30", "30 ngày qua"], ["nam", "Năm nay"], ["namtruoc", "Năm trước"]];

    function api(lenh, json) {
        return $.ajax({ url: "/HoSoDuAn/KhoHsApi", type: "POST", contentType: "application/json", dataType: "json", data: JSON.stringify({ Lenh: lenh, Json: json || {} }) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu."); }, function () { return "Mất kết nối, hãy thử lại."; });
    }
    function bao(m, loi) { (loi ? window.showErrorNotify : window.showSuccessNotify || window.toastr && toastr.success || alert)(E(m)); }
    function dungLuong(n) { n = +n || 0; return n >= 1048576 ? (n / 1048576).toFixed(1).replace(".", ",") + " MB" : n ? Math.max(1, Math.round(n / 1024)) + " KB" : ""; }
    function ngayVN(s) { if (!s) return ""; var d = typeof s === "string" && /^\d{4}-\d{2}-\d{2}$/.test(s) ? new Date(s + "T00:00:00") : (window.kendo ? kendo.parseDate(s) : new Date(s)); return d && !isNaN(d) ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear() : ""; }
    function ngayISO(s) { if (!s) return ""; var d = window.kendo ? kendo.parseDate(s) : new Date(s); return d && !isNaN(d) ? d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2) : ""; }
    function loaiTep(mr) {
        mr = String(mr || "").toLowerCase();
        if (/^\.pdf$/.test(mr)) return ["PDF", "pdf"]; if (/^\.(docx?|rtf|odt)$/.test(mr)) return ["DOC", "doc"]; if (/^\.(xlsx?|xlsm|csv|ods)$/.test(mr)) return ["XLS", "xls"];
        if (/^\.(pptx?|odp)$/.test(mr)) return ["PPT", "ppt"]; if (/^\.(jpe?g|png|gif|webp|bmp|heic|heif|jfif)$/.test(mr)) return ["ẢNH", "anh"]; if (/^\.(zip|rar|7z|tar|gz)$/.test(mr)) return ["NÉN", "nen"];
        return [(mr.replace(".", "") || "TỆP").toUpperCase().slice(0, 4), "khac"];
    }
    function mauLoai(s) { var h = 0; s = String(s || ""); for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return 1 + h % 8; }
    function urlTep(x, may, tai) {
        if (x.Goc === "LINK") return x.Url;
        if (x.Goc === "DB") return "/QuanLyDuAn/TepDb?nguon=" + encodeURIComponent(x.Nguon) + "&id=" + encodeURIComponent(x.Id) + (tai ? "&tai=1" : "");
        if (x.Goc === "FE") return "/" + String(x.Url || "").replace(/^\/+/, "");
        return "/Home/Download?filePath=" + encodeURIComponent(x.Url);
    }

    var SBKhoHs = window.SBKhoHs = {};
    SBKhoHs.mount = function (sel, duAnBanDau) {
        var $g = $(sel); if (!$g.length) return;
        var q = { sua: $g.data("sua") === 1, them: $g.data("them") === 1, dm: $g.data("dm") === 1 };
        var TAT_CA = "*", qGoc = null;   // 13/12: «Tất cả dự án» — gom tệp mọi dự án được xem (chỉ xem, không sửa thông tin lưu trữ)
        var st = { duAn: null, dsDuAn: [], dm: [], dmMap: {}, meta: {}, goc: {}, tep: [], may: "", chip: "", dmChon: "", tim: "", tg: "", loai: "", buoc: "", buocMap: {}, kieu: "ds", trang: 1, coTrang: 10, chon: {}, xem: null, tabXem: "xem", moCay: {} };
        try { st.kieu = localStorage.getItem("sbKhoHsKieu") || (window.matchMedia && matchMedia("(max-width: 767.98px)").matches ? "luoi" : "ds"); /* điện thoại mặc định dạng thẻ */ st.coTrang = +localStorage.getItem("sbKhoHsCo") || 10; } catch (e) { }

        $g.append(
            "<div class='khs-thanh'>" +
            "<label class='khs-duan'><span><i class='far fa-file-alt' aria-hidden='true'></i> Dự án:</span><select class='khs-duan-chon' aria-label='Chọn dự án'></select></label><span class='khs-qr' aria-label='Mã QR dự án'></span>" +
            "<div class='khs-chips' role='tablist' aria-label='Lọc nhanh'></div>" +
            "<div class='khs-thanh-phai'>" +
            "<div class='dropdown'><button type='button' class='btn khs-nut-them' data-toggle='dropdown' aria-haspopup='true' aria-expanded='false'><i class='fas fa-plus' aria-hidden='true'></i><span class='khs-chu-them'> Thêm hồ sơ</span> <i class='fas fa-angle-down' aria-hidden='true'></i></button>" +
            "<div class='dropdown-menu dropdown-menu-right khs-menu'>" +
            (q.them || q.sua ? "<button type='button' class='dropdown-item' data-mk='them'><i class='fas fa-upload' aria-hidden='true'></i> Tải hồ sơ lên</button>" : "") +
            (q.dm ? "<button type='button' class='dropdown-item' data-mk='danhmuc'><i class='fas fa-sitemap' aria-hidden='true'></i> Danh mục hồ sơ (cấu hình)</button>" : "") +
            "<button type='button' class='dropdown-item' data-mk='lichsu'><i class='fas fa-history' aria-hidden='true'></i> Lịch sử thay đổi của dự án</button>" +
            "<div class='dropdown-divider'></div>" +
            "<a class='dropdown-item' data-mk='hsc' href='/HoSoDuAn/HoSoChung?tab=tep'><i class='fas fa-folder-open' aria-hidden='true'></i> Hồ sơ chung (toàn hệ thống)</a>" +
            "<a class='dropdown-item' href='/HoSoDuAn/HoSoChung?tab=luutru'><i class='fas fa-hourglass-half' aria-hidden='true'></i> Hạn sử dụng hồ sơ</a>" +
            "<a class='dropdown-item' href='/HoSoDuAn/KhoLuuTru'><i class='fas fa-archive' aria-hidden='true'></i> Kho lưu trữ (bản giấy)</a>" +
            "</div></div></div></div>" +
            "<div class='khs-than'>" +
            "<aside class='khs-cot khs-cay' aria-label='Danh mục hồ sơ'><h2><button type='button' class='khs-cay-bat' aria-expanded='false'><span>Danh mục hồ sơ</span><small class='khs-cay-dang'></small><i class='fas fa-angle-down' aria-hidden='true'></i></button></h2><div class='khs-cay-ds' role='tree'></div></aside>" +
            "<div class='khs-cot khs-giua'>" +
            "<div class='khs-giua-dau'><h2>Danh sách hồ sơ <span class='khs-dem'></span></h2>" +
            "<div class='khs-loc'><label class='khs-tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' placeholder='Tìm tên hồ sơ, số hiệu...' aria-label='Tìm tên hồ sơ, số hiệu'></label>" +
            "<select class='khs-tg' aria-label='Lọc thời gian'>" + THOIGIAN.map(function (t) { return "<option value='" + t[0] + "'>" + t[1] + "</option>"; }).join("") + "</select>" +
            "<select class='khs-loai' aria-label='Lọc loại hồ sơ'><option value=''>Loại: Tất cả</option></select>" +
            "<select class='khs-buoc' aria-label='Lọc bước thực hiện' hidden><option value=''>Bước: Tất cả</option></select>" +
            "<span class='khs-kieu' role='group' aria-label='Kiểu hiển thị'><button type='button' data-kieu='ds' title='Dạng danh sách' aria-label='Dạng danh sách'><i class='fas fa-list' aria-hidden='true'></i></button><button type='button' data-kieu='luoi' title='Dạng lưới' aria-label='Dạng lưới'><i class='fas fa-th-large' aria-hidden='true'></i></button></span></div></div>" +
            "<div class='khs-hangloat' hidden></div>" +
            "<div class='khs-ds'></div>" +
            "<div class='khs-trang'></div></div>" +
            "<aside class='khs-cot khs-xem' aria-label='Xem trước hồ sơ' hidden></aside>" +
            "</div>");

        var $chon = $g.find(".khs-duan-chon");
        // ---------- dự án ----------
        api("duan").then(function (d) {
            st.dsDuAn = d.Bang[0] || []; q.moiDuAn = !!(d.Quyen && d.Quyen.MoiDuAn);
            if (!st.dsDuAn.length) { $g.find(".khs-ds").html(trong("Bạn chưa được giao dự án nào có hồ sơ.")); return; }
            var nho = null; try { nho = localStorage.getItem("sbKhoHsDuAn"); } catch (e) { }
            var coTatCa = st.dsDuAn.length > 1;
            // 13/12 chủ dự án: mặc định «Tất cả dự án»; chỉ mở thẳng một dự án khi đường dẫn có duAnId (link sâu từ màn dự án)
            if (coTatCa) nho = null;
            var dau = [duAnBanDau, nho].filter(function (v) { return v && ((coTatCa && v === TAT_CA) || st.dsDuAn.some(function (x) { return x.Id.toLowerCase() === String(v).toLowerCase(); })); })[0] || (coTatCa ? TAT_CA : st.dsDuAn[0].Id);
            var nguon = st.dsDuAn.map(function (x) { return { v: x.Id.toLowerCase(), t: (x.MaDuAn ? x.MaDuAn + " – " : "") + x.TenDuAn }; });
            if (coTatCa) nguon.unshift({ v: TAT_CA, t: "Tất cả dự án (" + st.dsDuAn.length + ")" });
            if (window.kendo && $.fn.kendoDropDownList) {
                $chon.kendoDropDownList({ dataTextField: "t", dataValueField: "v", dataSource: nguon, filter: "contains", value: String(dau).toLowerCase(), change: function () { napDuAn(this.value()); } });
            } else {
                $chon.html(nguon.map(function (x) { return "<option value='" + A(x.v) + "'>" + E(x.t) + "</option>"; }).join("")).val(String(dau).toLowerCase()).on("change", function () { napDuAn(this.value); });
            }
            napDuAn(String(dau).toLowerCase());
        }, function (m) { $g.find(".khs-ds").html(trong(m, true)); });

        function trong(m, loi) { return "<div class='khs-trong" + (loi ? " khs-loi" : "") + "'><i class='fas " + (loi ? "fa-exclamation-triangle" : "fa-folder-open") + "' aria-hidden='true'></i><p>" + E(m) + "</p></div>"; }

        function napDuAn(id) {
            st.duAn = id; st.chon = {}; st.trang = 1; st.dmChon = ""; dongXem();
            var tatCa = st.tatCa = id === TAT_CA; if (!qGoc) qGoc = $.extend({}, q);
            $g.toggleClass("khs-tatca", tatCa);
            try { localStorage.setItem("sbKhoHsDuAn", id); } catch (e) { }
            var u = new URL(location.href); u.searchParams.set("duAnId", id); history.replaceState(null, "", u.toString());
            var daK = !tatCa && (st.dsDuAn || []).filter(function (x) { return x.Id.toLowerCase() === String(id).toLowerCase(); })[0];   // 13/12: ảnh đại diện dự án cạnh QR (đổi theo quyền Cập nhật dự án / chủ trì)
            $g.find(".khs-qr").html((daK && window.SBDuAnAnh ? SBDuAnAnh.html(daK.Id, daK.MaDuAn, { sua: true, ten: daK.TenDuAn }) : "") + (!tatCa && window.SBChamNhanh && SBChamNhanh.qrNho ? SBChamNhanh.qrNho(id) : ""));
            $g.find("[data-mk='hsc']").attr("href", "/HoSoDuAn/HoSoChung?tab=tep" + (tatCa ? "" : "&duAnId=" + encodeURIComponent(id)));
            $g.find(".khs-nut-them").closest(".dropdown").prop("hidden", tatCa);
            $g.find(".khs-ds").html("<p class='khs-dang'>" + (tatCa ? "Đang gom hồ sơ của mọi dự án (có thể mất vài giây)..." : "Đang gom hồ sơ của dự án...") + "</p>"); $g.find(".khs-cay-ds, .khs-trang, .khs-dem").empty(); st.tep = []; st.meta = {};
            var p1 = api("doc", tatCa ? { DuAnId: st.dsDuAn[0].Id, TatCa: "1" } : { DuAnId: id }), p2 = $.ajax({ url: "/QuanLyDuAn/TepTatCa", data: tatCa ? { toanBo: true, khoDuAn: true } : { duAnId: id }   /* 14/12: gộp mọi dự án như chọn từng dự án — không lọc riêng tư Hồ sơ chung */, dataType: "json" });
            $.when(p1, p2).then(function (d, r2) {
                if (st.duAn !== id) return;
                var r = r2[0]; if (!r || !r.IsSuccess) { $g.find(".khs-ds").html(trong((r && r.Message) || "Không đọc được tệp của dự án.", true)); return; }
                qGoc.sua = qGoc.sua || !!(d.Quyen && d.Quyen.Sua); qGoc.them = qGoc.them || !!(d.Quyen && d.Quyen.Them); qGoc.dm = qGoc.dm || !!(d.Quyen && d.Quyen.DanhMuc);
                q.sua = !tatCa && qGoc.sua; q.them = !tatCa && qGoc.them; q.dm = qGoc.dm;
                st.dm = d.Bang[0] || []; st.dmMap = {}; st.dm.forEach(function (x) { x.Id = x.Id.toLowerCase(); x.ChaId = x.ChaId ? x.ChaId.toLowerCase() : ""; st.dmMap[x.Id] = x; });
                st.meta = {}; (tatCa ? [] : d.Bang[1] || []).forEach(function (m) { if (m.DanhMucId) m.DanhMucId = m.DanhMucId.toLowerCase(); st.meta[m.Nguon + "|" + m.TepId.toLowerCase()] = m; });
                // bảng 5: công việc → bước thực hiện (giai đoạn dự án) / công việc trong giai đoạn
                st.buocMap = {}; (d.Bang[4] || []).forEach(function (b) { st.buocMap[String(b.ViecId).toLowerCase()] = b; });
                st.goc = {}; (tatCa ? [] : d.Bang[3] || []).forEach(function (g) { st.goc[g.Nguon + "|" + g.TepId.toLowerCase()] = g; });   // thông tin gốc từ chứng từ sẵn có
                st.may = r.May || "";
                var thay = {}; if (tatCa) st.dsDuAn.forEach(function (x) { thay[x.Id.toLowerCase()] = x; });
                var anBo = 0; st.tep = ((r.Data && r.Data.Tep) || []).filter(function (x) { if (tatCa && !(x.DuAnId && thay[String(x.DuAnId).toLowerCase()])) return false; if (BO_NGUON[x.Nguon]) { anBo++; return false; } return true; });
                st.tep.forEach(function (x) { if (tatCa) { var da = thay[String(x.DuAnId).toLowerCase()]; x._da = da.MaDuAn || da.TenDuAn; } });
                st.tep.forEach(function (x) { x._k = x.Nguon + "|" + String(x.Id).toLowerCase(); });
                st.anBo = anBo; st.chuaDoc = (r.Data && r.Data.ChuaDoc) || [];
                gan(); veTatCa();
            }, function (m) { if (st.duAn === id) $g.find(".khs-ds").html(trong(typeof m === "string" ? m : "Không đọc được hồ sơ của dự án.", true)); });
        }

        // ---------- phân loại ----------
        function luatDm() {   // [ {id, nguon, tu} ] theo thứ tự cây: luật có từ khoá trước, luật nguồn sau, «*» cuối
            var co = [], tron = [], sao = null;
            thuTuCay().forEach(function (d) {
                String(d.TuXep || "").split(";").map(function (s) { return s.trim(); }).filter(Boolean).forEach(function (s) {
                    if (s === "*") { if (!sao) sao = d.Id; return; }
                    var p = s.split("~"); (p[1] ? co : tron).push({ id: d.Id, nguon: p[0].trim().toUpperCase(), tu: p[1] ? BO(p[1].trim()) : "" });   // «*~từ»: mọi nguồn, xét theo tên tệp
                });
            });
            return { co: co, tron: tron, sao: sao };
        }
        function thuTuCay() { var kq = []; (function di(cha) { con(cha).forEach(function (d) { kq.push(d); di(d.Id); }); })(""); return kq; }
        function con(cha) { return st.dm.filter(function (d) { return (d.ChaId || "") === (cha || "") && (cha || !d.ChaId || !st.dmMap[d.ChaId]); }).sort(function (a, b) { return a.ThuTu - b.ThuTu || String(a.Ten).localeCompare(b.Ten, "vi"); }); }
        function gan() {
            var l = luatDm();
            st.tep.forEach(function (x) {
                var m = st.meta[x._k] || null, g = st.goc[x._k] || {}; x._m = m; x._g = g;
                // hiển thị = thông tin lưu ở kho, thiếu thì lấy từ chứng từ gốc (đồng bộ sống, không chép)
                x._v = { SoHieu: (m && m.SoHieu) || g.SoHieu || "", TrangThai: (m && m.TrangThai) || g.TrangThai || (g.DaDuyet ? "DADUYET" : ""), QuanTrong: !!(m && m.QuanTrong) };
                var dm = m && m.DanhMucId && st.dmMap[m.DanhMucId] ? m.DanhMucId : "";
                x._tu = !dm;
                if (!dm) {
                    var chu = BO((g.LoaiHoSo || "") + " " + (x.Thuoc || "") + " " + (x.Ten || ""));
                    // 13/12: luật «*~từ» xét theo tên tệp (tên công việc dài hay chứa chữ chung chung), khớp trọn từ
                    var tenTep = " " + BO((g.LoaiHoSo || "") + " " + (x.Ten || "")).replace(/[^a-z0-9đ]+/g, " ") + " ";
                    var r = l.co.filter(function (r) { return r.nguon === x.Nguon && chu.indexOf(r.tu) >= 0; })[0]
                        || l.co.filter(function (r) { return r.nguon === "*" && tenTep.indexOf(" " + r.tu.replace(/[^a-z0-9đ]+/g, " ").trim() + " ") >= 0; })[0]
                        || l.tron.filter(function (r) { return r.nguon === x.Nguon; })[0];
                    dm = r ? r.id : l.sao || "";
                }
                x._dm = dm;
                x._loai = (m && m.LoaiHoSo) || g.LoaiHoSo || NGUON[x.Nguon] || x.Nguon;
                x._ngay = (m && m.NgayBanHanh) || g.NgayBanHanh || ""; x._ngayTai = x.Ngay || "";
                x._nhom = nhomCua(dm);
                var b = x.ViecId ? st.buocMap[String(x.ViecId).toLowerCase()] : null;
                x._buoc = b ? (b.GiaiDoan || "Chưa gắn bước") : (x.ViecId ? "Chưa gắn bước" : ""); x._buocTT = b ? +b.GiaiDoanThuTu || 999 : 1000; x._cvgd = b && b.CongViecGiaiDoan || "";
            });
        }
        function nhomCua(id) { var d = st.dmMap[id], n = 0; while (d && n++ < 20) { if (d.Nhom) return d.Nhom; d = st.dmMap[d.ChaId]; } return ""; }
        function trongNhanh(x, id) { var d = st.dmMap[x._dm], n = 0; while (d && n++ < 20) { if (d.Id === id) return true; d = st.dmMap[d.ChaId]; } return false; }

        // ---------- lọc ----------
        function quaChip(x) { return !st.chip || (st.chip === "QUANTRONG" ? !!(x._m && x._m.QuanTrong) : x._nhom === st.chip); }
        function quaLoc(x, boDm) {
            if (!quaChip(x)) return false;
            if (!boDm && st.dmChon && !trongNhanh(x, st.dmChon)) return false;
            if (st.tim && !(window.sbCo ? sbCo((x.Ten || "") + " " + x._v.SoHieu + " " + (x.Thuoc || ""), st.tim) : BO(x.Ten + " " + x._v.SoHieu).indexOf(BO(st.tim)) >= 0)) return false;
            if (st.loai && x._loai !== st.loai) return false;
            if (st.buoc && (st.buoc === "-" ? !!x._buoc : x._buoc !== st.buoc)) return false;   // «-»: tài liệu không thuộc công việc
            if (st.tg) {
                var d = window.kendo ? kendo.parseDate(x._ngay || x._ngayTai) : new Date(x._ngay || x._ngayTai); if (!d || isNaN(d)) return false;
                var nay = new Date(), y = nay.getFullYear();
                if (st.tg === "7" || st.tg === "30") { if (nay - d > +st.tg * 864e5) return false; }
                else if (st.tg === "nam" ? d.getFullYear() !== y : d.getFullYear() !== y - 1) return false;
            }
            return true;
        }
        function dsLoc() {
            return st.tep.filter(function (x) { return quaLoc(x); }).sort(function (a, b) {
                var qa = a._m && a._m.QuanTrong ? 1 : 0, qb = b._m && b._m.QuanTrong ? 1 : 0; if (qa !== qb) return qb - qa;
                return String(b._ngay || ngayISO(b._ngayTai)).localeCompare(String(a._ngay || ngayISO(a._ngayTai)));
            });
        }

        // ---------- vẽ ----------
        function veTatCa() { veChip(); veCay(); veLoai(); veBuoc(); veDs(); }
        function veChip() {
            var n = function (c) { return st.tep.filter(function (x) { return !c || (c === "QUANTRONG" ? !!(x._m && x._m.QuanTrong) : x._nhom === c); }).length; };
            var ds = [["", "Tất cả", "fa-file-alt"], ["QUANTRONG", "Quan trọng", "fa-check-circle"], ["KYTHUAT", "Kỹ thuật", "fa-cog"], ["PHAPLY", "Pháp lý", "fa-info-circle"]];
            $g.find(".khs-chips").html(ds.map(function (c) { return "<button type='button' role='tab' class='khs-chip' data-chip='" + c[0] + "' aria-selected='" + (st.chip === c[0]) + "'><i class='fas " + c[2] + "' aria-hidden='true'></i> " + c[1] + " <b>(" + n(c[0]) + ")</b></button>"; }).join(""));
        }
        function veCay() {
            var dem = {}; st.tep.forEach(function (x) { if (!quaLoc(x, true)) return; var d = st.dmMap[x._dm], k = 0; while (d && k++ < 20) { dem[d.Id] = (dem[d.Id] || 0) + 1; d = st.dmMap[d.ChaId]; } });
            var tong = st.tep.filter(function (x) { return quaLoc(x, true); }).length;
            function nut(d, cap) {
                var c = con(d.Id), mo = st.moCay[d.Id] !== false;
                return "<li role='treeitem' aria-expanded='" + (c.length ? mo : "") + "'><div class='khs-nut" + (st.dmChon === d.Id ? " dang" : "") + "' data-dm='" + d.Id + "' style='--cap:" + cap + "' tabindex='0'>" +
                    (c.length ? "<button type='button' class='khs-mo' data-mo='" + d.Id + "' aria-label='" + (mo ? "Thu gọn" : "Mở") + "'><i class='fas fa-angle-" + (mo ? "down" : "right") + "' aria-hidden='true'></i></button>" : "<span class='khs-mo-trong'></span>") +
                    "<i class='fas fa-folder khs-thumuc' aria-hidden='true'></i><span class='khs-ten'>" + E(d.Ten) + " <small>(" + (dem[d.Id] || 0) + ")</small></span></div>" +
                    (c.length && mo ? "<ul role='group'>" + c.map(function (x) { return nut(x, cap + 1); }).join("") + "</ul>" : "") + "</li>";
            }
            $g.find(".khs-cay-ds").html("<ul><li role='treeitem'><div class='khs-nut" + (!st.dmChon ? " dang" : "") + "' data-dm='' style='--cap:0' tabindex='0'><span class='khs-mo-trong'></span><i class='fas fa-folder khs-thumuc' aria-hidden='true'></i><span class='khs-ten'>Tất cả hồ sơ <small>(" + tong + ")</small></span></div></li>" +
                con("").map(function (d) { return nut(d, 0); }).join("") + "</ul>" +
                (st.anBo ? "<p class='khs-chu-phu'><i class='fas fa-info-circle' aria-hidden='true'></i> " + st.anBo + " ảnh chấm công / CCCD xem ở <a href='/HoSoDuAn/HoSoChung?tab=tep&duAnId=" + encodeURIComponent(st.duAn) + "'>Hồ sơ chung</a>.</p>" : "") +
                (st.chuaDoc && st.chuaDoc.length ? "<p class='khs-chu-phu khs-loi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Chưa đọc được: " + E(st.chuaDoc.join(", ")) + "</p>" : ""));
            /* 13/12 khổ hẹp: cây thu thành một dòng «Danh mục hồ sơ · <đang chọn>», bấm mới mở */
            var dc = st.dmChon && st.dmMap[st.dmChon]; $g.find(".khs-cay-dang").text(dc ? dc.Ten : "Tất cả");
        }
        function oDaBuoc(x) { var t = [x._da, x._buoc && x._buoc !== "Chưa gắn bước" ? x._buoc + (x._cvgd ? " › " + x._cvgd : "") : ""].filter(Boolean).join(" · "); return t ? "<small class='khs-da' title='" + A(t) + "'><i class='far " + (x._da ? "fa-folder" : "fa-stream") + "' aria-hidden='true'></i> " + E(t) + "</small>" : ""; }
        function veBuoc() {   // 13/12: lọc tài liệu công việc theo bước thực hiện của dự án
            var co = {}, tt = {}, ngoai = 0; st.tep.forEach(function (x) { if (x._buoc) { co[x._buoc] = (co[x._buoc] || 0) + 1; tt[x._buoc] = x._buocTT; } else ngoai++; });
            var ds = Object.keys(co).sort(function (a, b) { return tt[a] - tt[b] || a.localeCompare(b, "vi"); }), $b = $g.find(".khs-buoc"), v = st.buoc;
            if (!ds.length) { $b.prop("hidden", true); st.buoc = ""; return; }
            $b.prop("hidden", false).html("<option value=''>Bước: Tất cả</option>" + ds.map(function (k) { return "<option value='" + A(k) + "'>" + E(k) + " (" + co[k] + ")</option>"; }).join("") + (ngoai ? "<option value='-'>Không thuộc công việc (" + ngoai + ")</option>" : ""));
            if (v && (co[v] || (v === "-" && ngoai))) $b.val(v); else { st.buoc = ""; $b.val(""); }
        }
        function veLoai() {
            var co = {}; st.tep.forEach(function (x) { co[x._loai] = 1; });
            var $l = $g.find(".khs-loai"), v = st.loai;
            $l.html("<option value=''>Loại: Tất cả</option>" + Object.keys(co).sort(function (a, b) { return a.localeCompare(b, "vi"); }).map(function (k) { return "<option value='" + A(k) + "'>" + E(k) + "</option>"; }).join("")).val(co[v] ? v : "");
            if (!co[v]) st.loai = "";
        }
        function oTT(x) { var t = TT[x._v.TrangThai]; return t ? "<span class='khs-tt khs-tt-" + t[2] + "'><i class='fas " + t[1] + "' aria-hidden='true'></i> " + t[0] + "</span>" : "<span class='khs-tt khs-tt-chua' title='Chưa đặt trạng thái'>—</span>"; }
        function oNgay(x) { return x._ngay ? ngayVN(x._ngay) : "<span class='khs-mo-chu' title='Chưa có ngày ban hành — ngày tải lên'>" + ngayVN(x._ngayTai) + "</span>"; }
        function oLoai(x) { return "<span class='khs-loai-nhan' style='--mau:var(--chart-" + mauLoai(x._loai) + ", var(--primary-color))'>" + E(x._loai) + "</span>"; }
        function icon(x) { var l = loaiTep(x.MoRong); return "<span class='khs-ico khs-ico-" + l[1] + "' aria-hidden='true'>" + E(l[0]) + "</span>"; }
        function veDs() {
            var ds = dsLoc(), tong = ds.length, so = Math.max(1, Math.ceil(tong / st.coTrang)); st.trang = Math.min(st.trang, so);
            var trang = ds.slice((st.trang - 1) * st.coTrang, st.trang * st.coTrang);
            $g.find(".khs-dem").text("(" + tong + ")");
            $g.find(".khs-kieu button").each(function () { this.setAttribute("aria-pressed", String(this.getAttribute("data-kieu") === st.kieu)); });
            var $ds = $g.find(".khs-ds");
            if (!tong) { $ds.html(trong(st.tep.length ? "Không có hồ sơ phù hợp bộ lọc." : "Dự án chưa có hồ sơ nào." + (q.them || q.sua ? " Bấm «Thêm hồ sơ» để tải lên." : ""))); $g.find(".khs-trang").empty(); veHangLoat(); return; }
            if (st.kieu === "luoi") {
                $ds.html("<div class='khs-luoi'>" + trang.map(function (x) {
                    return "<div class='khs-the" + (st.xem && st.xem._k === x._k ? " dang" : "") + "' data-k='" + A(x._k) + "' tabindex='0'>" +
                        "<label class='khs-chon-o'><input type='checkbox' data-chon='" + A(x._k) + "'" + (st.chon[x._k] ? " checked" : "") + " aria-label='Chọn " + A(x.Ten) + "'></label>" +
                        (x._m && x._m.QuanTrong ? "<i class='fas fa-star khs-sao' title='Quan trọng' aria-hidden='true'></i>" : "") + icon(x) +
                        "<b class='khs-the-ten' title='" + A(x.Ten + x.MoRong) + "'>" + E(x.Ten) + "</b>" + oDaBuoc(x) + "<small>" + E(x._v.SoHieu) + (x._v.SoHieu ? " · " : "") + oNgay(x) + "</small>" + oLoai(x) + oTT(x) + "</div>";
                }).join("") + "</div>");
            } else {
                var tatChon = trang.length && trang.every(function (x) { return st.chon[x._k]; });
                $ds.html("<div class='khs-bang-cuon'><table class='khs-bang'><thead><tr><th scope='col' class='khs-c-chon'><input type='checkbox' data-chon-trang aria-label='Chọn cả trang'" + (tatChon ? " checked" : "") + "></th><th scope='col'>Tên hồ sơ</th><th scope='col'>Số hiệu</th><th scope='col'>Ngày ban hành</th><th scope='col'>Loại hồ sơ</th><th scope='col'>Trạng thái</th><th scope='col' class='khs-c-tt'>Thao tác</th></tr></thead><tbody>" +
                    trang.map(function (x) {
                        return "<tr data-k='" + A(x._k) + "' class='" + (st.xem && st.xem._k === x._k ? "dang" : "") + "'><td class='khs-c-chon'><input type='checkbox' data-chon='" + A(x._k) + "'" + (st.chon[x._k] ? " checked" : "") + " aria-label='Chọn " + A(x.Ten) + "'></td>" +
                            "<td><div class='khs-c-ten'>" + icon(x) + "<span><button type='button' class='khs-ten-nut' data-xem='" + A(x._k) + "' title='" + A(x.Ten + x.MoRong) + "'>" + E(x.Ten) + "</button>" + (x._m && x._m.QuanTrong ? " <i class='fas fa-star khs-sao' title='Quan trọng' aria-label='Quan trọng'></i>" : "") +
                            oDaBuoc(x) + (x._v.SoHieu ? "<small class='khs-sh-phu'>Số hiệu: " + E(x._v.SoHieu) + "</small>" : "") + (x._tu ? "<small class='khs-tuxep' title='Tự xếp theo nguồn — bấm Sửa để phân loại'>" + E(NGUON[x.Nguon] || x.Nguon) + (x.Thuoc ? " · " + E(x.Thuoc) : "") + "</small>" : (x.Thuoc ? "<small>" + E(x.Thuoc) + "</small>" : "")) + "</span></div></td>" +
                            "<td>" + E(x._v.SoHieu) + "</td><td>" + oNgay(x) + "</td><td>" + oLoai(x) + "</td><td>" + oTT(x) + "</td>" +
                            "<td class='khs-c-tt'><span class='khs-nut-dong'><button type='button' data-xem='" + A(x._k) + "' title='Xem' aria-label='Xem'><i class='fas fa-eye' aria-hidden='true'></i></button><button type='button' data-tai='" + A(x._k) + "' title='Tải về' aria-label='Tải về'><i class='fas fa-download' aria-hidden='true'></i></button><button type='button' data-them='" + A(x._k) + "' title='Thêm thao tác' aria-label='Thêm thao tác'><i class='fas fa-ellipsis-v' aria-hidden='true'></i></button></span></td></tr>";
                    }).join("") + "</tbody></table></div>");
            }
            veTrang(tong, so); veHangLoat();
        }
        function veTrang(tong, so) {
            var tu = (st.trang - 1) * st.coTrang + 1, den = Math.min(tong, st.trang * st.coTrang), s = [];
            function nut(i, nd, nhan) { return "<button type='button' data-trang='" + i + "'" + (i === st.trang && !nhan ? " aria-current='page' class='dang'" : "") + (i < 1 || i > so ? " disabled" : "") + " aria-label='" + A(nhan || ("Trang " + i)) + "'>" + nd + "</button>"; }
            s.push(nut(1, "<i class='fas fa-angle-double-left' aria-hidden='true'></i>", "Trang đầu"), nut(st.trang - 1, "<i class='fas fa-angle-left' aria-hidden='true'></i>", "Trang trước"));
            var a = Math.max(1, st.trang - 1), b = Math.min(so, a + 2); a = Math.max(1, b - 2);
            for (var i = a; i <= b; i++) s.push(nut(i, i));
            if (b < so) s.push("<span class='khs-ba-cham'>…</span>", nut(so, so));
            s.push(nut(st.trang + 1, "<i class='fas fa-angle-right' aria-hidden='true'></i>", "Trang sau"), nut(so, "<i class='fas fa-angle-double-right' aria-hidden='true'></i>", "Trang cuối"));
            $g.find(".khs-trang").html("<span class='khs-trang-chu'>Hiển thị " + tu + " - " + den + " / " + tong + "</span><select class='khs-co' aria-label='Số dòng mỗi trang'>" + [10, 20, 50, 100].map(function (n) { return "<option value='" + n + "'" + (n === st.coTrang ? " selected" : "") + ">" + n + " / trang</option>"; }).join("") + "</select><span class='khs-trang-nut'>" + s.join("") + "</span>");
        }
        function chonDs() { return st.tep.filter(function (x) { return st.chon[x._k]; }); }
        function veHangLoat() {
            var c = chonDs(), $h = $g.find(".khs-hangloat");
            if (!c.length) { $h.prop("hidden", true).empty(); return; }
            $h.prop("hidden", false).html("<b>Đã chọn " + c.length + "</b>" +
                (q.sua ? "<button type='button' class='btn' data-hl='sua'><i class='fas fa-tags' aria-hidden='true'></i> Phân loại hàng loạt</button>" : "") +
                "<button type='button' class='btn' data-hl='tai'><i class='fas fa-download' aria-hidden='true'></i> Tải về</button>" +
                (window.sbChiaSeTep ? "<button type='button' class='btn' data-hl='chiase'><i class='fas fa-share-alt' aria-hidden='true'></i> Chia sẻ</button>" : "") +
                "<button type='button' class='btn' data-hl='bo'><i class='fas fa-times' aria-hidden='true'></i> Bỏ chọn</button>");
        }

        // ---------- xem trước ----------
        function tim(k) { return st.tep.filter(function (x) { return x._k === k; })[0]; }
        function moXem(x, tab) {
            st.xem = x; st.tabXem = tab || st.tabXem || "xem";
            $g.find("[data-k].dang, tr.dang").removeClass("dang"); $g.find("[data-k='" + x._k.replace(/'/g, "") + "']").addClass("dang");
            var $x = $g.find(".khs-xem").prop("hidden", false); $g.addClass("co-xem");
            $x.html("<div class='khs-keo' role='separator' aria-orientation='vertical' aria-label='Kéo để đổi độ rộng cột xem' title='Kéo sang trái để xem rộng hơn — bấm đúp: về mặc định'></div><div class='khs-xem-dau'>" + icon(x) + "<div><b title='" + A(x.Ten + x.MoRong) + "'>" + E(x.Ten) + "</b><small>" + [x._v.SoHieu, ngayVN(x._ngay || x._ngayTai), dungLuong(x.DoLon)].filter(Boolean).map(E).join(" <i>|</i> ") + "</small></div>" +
                "<button type='button' class='khs-xem-dong' data-xem-to title='Toàn màn hình' aria-label='Xem toàn màn hình' aria-pressed='false'><i class='fas fa-expand' aria-hidden='true'></i></button>" +
                "<button type='button' class='khs-xem-dong' data-xem-dong title='Đóng (Esc)' aria-label='Đóng xem trước'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
                "<div class='khs-xem-tab' role='tablist'>" + [["xem", "Xem văn bản", "fa-file-alt"], ["tt", "Thông tin", "fa-info-circle"], ["ls", "Lịch sử", "fa-history"]].map(function (t) { return "<button type='button' role='tab' data-tab='" + t[0] + "' aria-selected='" + (st.tabXem === t[0]) + "'><i class='far " + t[2].replace("fa-", "fa-") + "' aria-hidden='true'></i> " + t[1] + "</button>"; }).join("") + "</div>" +
                "<div class='khs-xem-than'></div>" +
                "<div class='khs-xem-chan'><button type='button' class='btn' data-xc='tai'><i class='fas fa-download' aria-hidden='true'></i> Tải xuống</button><button type='button' class='btn' data-xc='in'><i class='fas fa-print' aria-hidden='true'></i> In</button><button type='button' class='btn' data-xc='to'><i class='fas fa-external-link-alt' aria-hidden='true'></i> Mở rộng</button></div>");
            veTabXem(); toXem($g.hasClass("xem-to"));
        }
        function toXem(bat) {   // toàn màn hình cột xem
            $g.toggleClass("xem-to", !!bat);
            $g.find("[data-xem-to]").attr({ "aria-pressed": String(!!bat), title: bat ? "Thu nhỏ (Esc)" : "Toàn màn hình" }).find("i").attr("class", "fas " + (bat ? "fa-compress" : "fa-expand"));
        }
        function veTabXem() {
            var x = st.xem, $t = $g.find(".khs-xem-than").empty(); if (!x) return;
            $g.find(".khs-xem-tab [data-tab]").each(function () { this.setAttribute("aria-selected", String(this.getAttribute("data-tab") === st.tabXem)); });
            if (st.tabXem === "xem") {
                if (!window.sbXemTepDs) { $t.html(trong("Trình xem tệp chưa sẵn sàng — bấm Mở rộng.")); return; }
                var $v = $("<div class='khs-xem-nhung'></div>").appendTo($t);
                window.sbXemTepDs([x], 0, { vao: $v[0], nguon: NGUON[x.Nguon] || "" });
            } else if (st.tabXem === "tt") {
                var m = x._m || {}, d = st.dmMap[x._dm];
                var dong = function (n, v) { return v ? "<dt>" + n + "</dt><dd>" + v + "</dd>" : ""; };
                $t.html("<dl class='khs-tt-ds'>" + dong("Danh mục", E(duongDm(x._dm)) + (x._tu ? " <small class='khs-tuxep'>(tự xếp)</small>" : "")) + dong("Loại hồ sơ", oLoai(x)) + dong("Số hiệu", E(x._v.SoHieu) + (!m.SoHieu && x._g.SoHieu ? " <small class='khs-tuxep'>(theo chứng từ gốc)</small>" : "")) +
                    dong("Ngày ban hành", x._ngay ? ngayVN(x._ngay) + (!m.NgayBanHanh && x._g.NgayBanHanh ? " <small class='khs-tuxep'>(theo chứng từ gốc)</small>" : "") : "") + dong("Trạng thái", oTT(x)) + dong("Quan trọng", m.QuanTrong ? "<i class='fas fa-star khs-sao' aria-hidden='true'></i> Có" : "") + dong("Ghi chú", E(m.GhiChu || "")) +
                    dong("Nguồn", E(NGUON[x.Nguon] || x.Nguon) + (x.Thuoc ? " · " + E(x.Thuoc) : "")) + dong("Người tải lên", E(x.Nguoi || "")) + dong("Ngày tải lên", ngayVN(x._ngayTai)) + dong("Dung lượng", dungLuong(x.DoLon)) +
                    dong("Cập nhật thông tin", m.NguoiSua ? E(m.NguoiSua) + " · " + ngayVN(m.NgaySua) : "") + "</dl>" +
                    "<div class='khs-tt-nut'>" + (q.sua ? "<button type='button' class='btn' data-sua='" + A(x._k) + "'><i class='fas fa-pen' aria-hidden='true'></i> Sửa thông tin</button>" : "") +
                    (window.sbTepMoGoc ? "<button type='button' class='btn' data-goc='" + A(x._k) + "'><i class='fas fa-external-link-alt' aria-hidden='true'></i> Mở chức năng gốc</button>" : "") + "</div>");
            } else {
                $t.html("<p class='khs-dang'>Đang tải lịch sử...</p>");
                api("ls", { DuAnId: st.tatCa ? x.DuAnId : st.duAn, Nguon: x.Nguon, TepId: x.Id }).then(function (d) {
                    if (st.xem !== x || st.tabXem !== "ls") return;
                    var ds = d.Bang[0] || [];
                    $t.html(ds.length ? "<ol class='khs-ls'>" + ds.map(function (r) {
                        return "<li><div><b>" + E(r.ThaoTac) + "</b> · " + E(r.Nguoi || "") + " · " + (window.kendo ? kendo.toString(kendo.parseDate(r.Luc), "dd/MM/yyyy HH:mm") : E(r.Luc)) + (r.DaPhucHoi ? " <small>(đã phục hồi)</small>" : "") + "</div>" +
                            "<small>" + E(moTaDoi(r.Truoc, r.Sau)) + "</small>" +
                            (q.sua && !r.DaPhucHoi && r.ThaoTac !== "Thêm tệp" ? "<button type='button' class='btn khs-nut-nho' data-phuchoi='" + A(r.Lo) + "' title='Trả thông tin về như trước lần này (cả lô)'><i class='fas fa-undo' aria-hidden='true'></i> Phục hồi</button>" : "") + "</li>";
                    }).join("") + "</ol>" : trong("Chưa có thay đổi thông tin lưu trữ. Tệp đang theo thông tin gốc."));
                }, function (m) { $t.html(trong(m, true)); });
            }
        }
        function moTaDoi(t, s) {
            var a = {}, b = {}; try { a = t ? JSON.parse(t) : {}; b = s ? JSON.parse(s) : {}; } catch (e) { }
            var ten = { DanhMucId: "Danh mục", LoaiHoSo: "Loại", SoHieu: "Số hiệu", NgayBanHanh: "Ngày ban hành", TrangThai: "Trạng thái", QuanTrong: "Quan trọng", GhiChu: "Ghi chú", TenFile: "Tệp" };
            var gt = function (k, v) { if (v == null || v === "") return "—"; if (k === "DanhMucId") return (st.dmMap[String(v).toLowerCase()] || {}).Ten || "?"; if (k === "TrangThai") return (TT[v] || [v])[0]; if (k === "QuanTrong") return v ? "Có" : "Không"; if (k === "NgayBanHanh") return ngayVN(v); return String(v); };
            return Object.keys(ten).filter(function (k) { return String(a[k] == null ? "" : a[k]) !== String(b[k] == null ? "" : b[k]); }).map(function (k) { return ten[k] + ": " + gt(k, a[k]) + " → " + gt(k, b[k]); }).join("; ");
        }
        function duongDm(id) { var p = [], d = st.dmMap[id], n = 0; while (d && n++ < 20) { p.unshift(d.Ten); d = st.dmMap[d.ChaId]; } return p.join(" › ") || "—"; }
        function dongXem() { st.xem = null; $g.removeClass("co-xem xem-to"); var $x = $g.find(".khs-xem"); $x.find(".xt").each(function () { var d = $(this).data("xtDong"); if (d) d(); }); $x.prop("hidden", true).empty(); $g.find(".dang[data-k], tr.dang").removeClass("dang"); }
        function taiVe(x) { var a = document.createElement("a"); a.href = urlTep(x, st.may, true); a.download = x.Ten + (x.MoRong || ""); a.rel = "noopener"; document.body.appendChild(a); a.click(); a.remove(); }

        // ---------- sửa thông tin (một hoặc hàng loạt) ----------
        function optDm(chon) { return "<option value=''>(Tự xếp theo nguồn)</option>" + thuTuCay().map(function (d) { var cap = 0, c = d, n = 0; while (c.ChaId && st.dmMap[c.ChaId] && n++ < 20) { cap++; c = st.dmMap[c.ChaId]; } return "<option value='" + d.Id + "'" + (d.Id === chon ? " selected" : "") + ">" + "   ".repeat(cap) + E(d.Ten) + "</option>"; }).join(""); }
        function optTT(chon, giu) { return (giu ? "<option value='__'>(Giữ nguyên)</option>" : "") + "<option value=''" + (!giu && !chon ? " selected" : "") + ">(Chưa đặt)</option>" + Object.keys(TT).map(function (k) { return "<option value='" + k + "'" + (k === chon ? " selected" : "") + ">" + TT[k][0] + "</option>"; }).join(""); }
        function dsLoaiGoiY() { var co = {}; st.tep.forEach(function (x) { if (x._m && x._m.LoaiHoSo) co[x._m.LoaiHoSo] = 1; }); ["Nghiệm thu", "Công văn", "Khối lượng", "Hợp đồng", "Quyết định", "Quy trình", "Biên bản", "Tài liệu kỹ thuật", "Tài chính", "Phụ lục"].forEach(function (k) { co[k] = 1; }); return Object.keys(co).sort(function (a, b) { return a.localeCompare(b, "vi"); }); }
        function hop(tieuDe, html, luu, rong) {
            var $w = $("<div class='khs-hop'>" + html + "<div class='khs-hop-chan'><button type='button' class='btn' data-hop='huy'>Huỷ</button><button type='button' class='btn btn-primary' data-hop='luu'><i class='fas fa-save' aria-hidden='true'></i> Lưu</button></div></div>").appendTo("body");
            var w = $w.kendoWindow({ title: tieuDe, modal: true, width: Math.min(rong || 560, window.innerWidth - 16), actions: ["Close"], close: function () { setTimeout(function () { w.destroy(); }, 0); } }).data("kendoWindow");
            w.center().open();
            $w.on("click", "[data-hop='huy']", function () { w.close(); });
            $w.on("click", "[data-hop='luu']", function () { var $b = $(this).prop("disabled", true); $.when(luu($w)).then(function (ok) { if (ok !== false) w.close(); else $b.prop("disabled", false); }, function () { $b.prop("disabled", false); }); });
            $w.on("keydown", function (e) { if (e.key === "Escape") w.close(); });
            setTimeout(function () { $w.find("input,select,textarea").filter(":visible").first().trigger("focus"); }, 50);
            return $w;
        }
        function form(m, nhieu, g) {
            m = m || {}; g = g || {};
            var ph = function (v) { return v ? " placeholder='Theo chứng từ gốc: " + A(v) + "'" : ""; };
            return "<div class='khs-form'>" +
                (nhieu ? "<p class='khs-chu-phu'><i class='fas fa-info-circle' aria-hidden='true'></i> Áp cho " + nhieu + " hồ sơ. Ô để trống / «Giữ nguyên» không đổi.</p>" :
                    (g.SoHieu || g.NgayBanHanh || g.LoaiHoSo || g.TrangThai ? "<p class='khs-chu-phu'><i class='fas fa-link' aria-hidden='true'></i> Tệp thuộc chứng từ sẵn có" + (g.SoHieu ? " số " + E(g.SoHieu) : "") + (g.NgayBanHanh ? " ngày " + ngayVN(g.NgayBanHanh) : "") + (g.TrangThai && TT[g.TrangThai] ? " (" + TT[g.TrangThai][0].toLowerCase() + ")" : "") + ". Ô để trống = tự lấy theo chứng từ gốc.</p>" : "")) +
                "<label><span>Danh mục hồ sơ</span><select name='DanhMucId'>" + (nhieu ? "<option value='__' selected>(Giữ nguyên)</option>" : "") + optDm(nhieu ? "__" : m.DanhMucId || "") + "</select></label>" +
                "<div class='khs-hai'><label><span>Loại hồ sơ</span><input name='LoaiHoSo' list='khsLoaiGoiY' maxlength='100' value='" + A(m.LoaiHoSo || "") + "'" + (nhieu ? " placeholder='(Giữ nguyên)'" : ph(g.LoaiHoSo)) + "></label>" +
                (nhieu ? "" : "<label><span>Số hiệu</span><input name='SoHieu' maxlength='100' value='" + A(m.SoHieu || "") + "'" + ph(g.SoHieu) + "></label>") + "</div>" +
                "<datalist id='khsLoaiGoiY'>" + dsLoaiGoiY().map(function (k) { return "<option value='" + A(k) + "'>"; }).join("") + "</datalist>" +
                "<div class='khs-hai'><label><span>Ngày ban hành</span><input type='date' name='NgayBanHanh' value='" + A(m.NgayBanHanh || "") + "'></label>" +
                "<label><span>Trạng thái</span><select name='TrangThai'>" + optTT(m.TrangThai || "", !!nhieu) + "</select></label></div>" +
                "<label class='khs-o-chon'>" + (nhieu ? "<select name='QuanTrong'><option value='__'>Quan trọng: (Giữ nguyên)</option><option value='1'>Đánh dấu quan trọng</option><option value='0'>Bỏ quan trọng</option></select>" : "<input type='checkbox' name='QuanTrong'" + (m.QuanTrong ? " checked" : "") + "> <span>Hồ sơ quan trọng</span>") + "</label>" +
                (nhieu ? "" : "<label><span>Ghi chú</span><textarea name='GhiChu' rows='2' maxlength='1000'>" + E(m.GhiChu || "") + "</textarea></label>") + "</div>";
        }
        function docForm($w, goc, nhieu) {
            var v = function (n) { var $i = $w.find("[name='" + n + "']"); return $i.is(":checkbox") ? $i.prop("checked") : $i.val(); };
            var o = $.extend({}, goc);
            if (!nhieu || v("DanhMucId") !== "__") o.DanhMucId = v("DanhMucId");
            if (!nhieu || v("LoaiHoSo")) o.LoaiHoSo = v("LoaiHoSo");
            if (!nhieu) { o.SoHieu = v("SoHieu"); o.GhiChu = v("GhiChu"); o.QuanTrong = v("QuanTrong"); }
            else if (v("QuanTrong") !== "__") o.QuanTrong = v("QuanTrong") === "1";
            if (!nhieu || v("NgayBanHanh")) o.NgayBanHanh = v("NgayBanHanh");
            if (!nhieu || v("TrangThai") !== "__") o.TrangThai = v("TrangThai");
            return o;
        }
        function metaGoc(x) { var m = x._m || {}; return { Nguon: x.Nguon, TepId: x.Id, DanhMucId: m.DanhMucId || "", LoaiHoSo: m.LoaiHoSo || "", SoHieu: m.SoHieu || "", NgayBanHanh: m.NgayBanHanh || "", TrangThai: m.TrangThai || "", QuanTrong: !!m.QuanTrong, GhiChu: m.GhiChu || "" }; }
        function luuMeta(teps, thongBao) {
            return api("luu", { DuAnId: st.duAn, Teps: teps }).then(function () {
                teps.forEach(function (t) { var k = t.Nguon + "|" + String(t.TepId).toLowerCase(); st.meta[k] = $.extend({}, st.meta[k] || {}, t, { DanhMucId: t.DanhMucId ? String(t.DanhMucId).toLowerCase() : null, NguoiSua: "bạn", NgaySua: new Date().toISOString() }); });
                gan(); veTatCa(); if (st.xem) { st.xem = tim(st.xem._k); if (st.xem) moXem(st.xem); }
                bao(thongBao || "Đã lưu thông tin hồ sơ.");
            }, function (m) { bao(m, true); return $.Deferred().reject(); });
        }
        function suaMot(x) { hop("Thông tin hồ sơ — " + x.Ten, form(x._m, 0, x._g), function ($w) { return luuMeta([docForm($w, metaGoc(x))]); }); }
        function suaNhieu(ds) { hop("Phân loại " + ds.length + " hồ sơ", form({}, ds.length), function ($w) { return luuMeta(ds.map(function (x) { return docForm($w, metaGoc(x), true); }), "Đã phân loại " + ds.length + " hồ sơ."); }); }
        function datQuanTrong(x) { var o = metaGoc(x); o.QuanTrong = !o.QuanTrong; luuMeta([o], o.QuanTrong ? "Đã đánh dấu quan trọng." : "Đã bỏ đánh dấu quan trọng."); }

        // ---------- thêm hồ sơ ----------
        function themHoSo() {
            var $w = hop("Tải hồ sơ lên dự án", "<label class='khs-chon-tep'><i class='fas fa-cloud-upload-alt' aria-hidden='true'></i><span>Chọn tệp (có thể nhiều tệp) hoặc kéo thả vào đây</span><input type='file' name='tep' multiple></label><ul class='khs-tep-ds'></ul>" + form({ DanhMucId: st.dmChon || "" }), function ($w) {
                var f = $w.find("input[name='tep']")[0].files; if (!f || !f.length) { bao("Chọn ít nhất một tệp.", true); return false; }
                var fd = new FormData(), thuMuc = window.kendo ? kendo.guid() : String(Date.now());
                fd.append("FolderName", thuMuc); [].forEach.call(f, function (x) { fd.append("file", x); });
                var tt = docForm($w, {}); delete tt.Nguon; delete tt.TepId;
                return $.ajax({ type: "POST", url: "/Home/UploadFile", data: fd, contentType: false, processData: false }).then(function (r) {
                    if (r && r.IsSuccess === false) return $.Deferred().reject(r.Message || "Không tải tệp lên được.");
                    return $.ajax({ url: "/HoSoDuAn/KhoHsThem", type: "POST", contentType: "application/json", dataType: "json", data: JSON.stringify({ DuAnId: st.duAn, FolderUpload: thuMuc, ThongTin: tt }) });
                }).then(function (r) {
                    if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Không lưu được hồ sơ.");
                    bao("Đã thêm " + f.length + " hồ sơ."); napDuAn(st.duAn);
                }, function (m) { bao(typeof m === "string" ? m : "Không tải tệp lên được.", true); return $.Deferred().reject(); });
            }, 600);
            var $f = $w.find("input[name='tep']");
            $f.on("change", function () { $w.find(".khs-tep-ds").html([].map.call(this.files, function (x) { return "<li>" + icon({ MoRong: "." + x.name.split(".").pop() }) + E(x.name) + " <small>" + dungLuong(x.size) + "</small></li>"; }).join("")); });
            $w.find(".khs-chon-tep").on("dragover", function (e) { e.preventDefault(); $(this).addClass("keo"); }).on("dragleave drop", function (e) { $(this).removeClass("keo"); if (e.type === "drop") { e.preventDefault(); $f[0].files = e.originalEvent.dataTransfer.files; $f.trigger("change"); } });
        }

        // ---------- danh mục (cấu hình) ----------
        function cauHinhDm() {
            var $w = $("<div class='khs-hop khs-hop-dm'><p class='khs-chu-phu'><i class='fas fa-info-circle' aria-hidden='true'></i> Cây danh mục dùng chung mọi dự án. «Tự xếp» = luật xếp tệp chưa phân loại: mã nguồn (vd <code>PHIEUCHI</code>) hoặc <code>NGUON~từ khoá</code>, cách nhau «;», <code>*</code> = còn lại. Mọi thay đổi có lịch sử.</p><div class='khs-dm-ds'></div><div class='khs-hop-chan'><button type='button' class='btn' data-dm-them><i class='fas fa-plus' aria-hidden='true'></i> Thêm danh mục</button><button type='button' class='btn' data-hop='huy'>Đóng</button></div></div>").appendTo("body");
            var w = $w.kendoWindow({ title: "Danh mục hồ sơ", modal: true, width: Math.min(820, window.innerWidth - 16), actions: ["Close"], close: function () { setTimeout(function () { w.destroy(); napDuAn(st.duAn); }, 0); } }).data("kendoWindow");
            function ve() {
                $w.find(".khs-dm-ds").html("<div class='khs-bang-cuon'><table class='khs-bang'><thead><tr><th scope='col'>Tên</th><th scope='col'>Thuộc</th><th scope='col'>Thứ tự</th><th scope='col'>Chip</th><th scope='col'>Tự xếp</th><th scope='col' class='khs-c-tt'>Thao tác</th></tr></thead><tbody>" +
                    thuTuCay().map(function (d) { return "<tr data-dm-id='" + d.Id + "'><td>" + E(d.Ten) + "</td><td>" + E(d.ChaId && st.dmMap[d.ChaId] ? st.dmMap[d.ChaId].Ten : "—") + "</td><td>" + d.ThuTu + "</td><td>" + E(d.Nhom === "KYTHUAT" ? "Kỹ thuật" : d.Nhom === "PHAPLY" ? "Pháp lý" : "") + "</td><td><small>" + E(d.TuXep || "") + "</small></td><td class='khs-c-tt'><span class='khs-nut-dong'><button type='button' data-dm-sua='" + d.Id + "' title='Sửa' aria-label='Sửa'><i class='fas fa-pen' aria-hidden='true'></i></button><button type='button' data-dm-xoa='" + d.Id + "' title='Xoá' aria-label='Xoá'><i class='fas fa-trash-alt' aria-hidden='true'></i></button></span></td></tr>"; }).join("") + "</tbody></table></div>");
            }
            function sua(d) {
                d = d || { Id: "", ChaId: "", Ten: "", ThuTu: 0, Nhom: "", TuXep: "" };
                hop(d.Id ? "Sửa danh mục" : "Thêm danh mục", "<div class='khs-form'><label><span>Tên danh mục</span><input name='Ten' maxlength='200' value='" + A(d.Ten) + "'></label>" +
                    "<div class='khs-hai'><label><span>Thuộc</span><select name='ChaId'><option value=''>(Gốc)</option>" + thuTuCay().filter(function (x) { return x.Id !== d.Id; }).map(function (x) { return "<option value='" + x.Id + "'" + (x.Id === d.ChaId ? " selected" : "") + ">" + E(x.Ten) + "</option>"; }).join("") + "</select></label>" +
                    "<label><span>Thứ tự</span><input type='number' name='ThuTu' value='" + (+d.ThuTu || 0) + "'></label></div>" +
                    "<label><span>Chip lọc nhanh</span><select name='Nhom'><option value=''>(Theo danh mục cha)</option><option value='KYTHUAT'" + (d.Nhom === "KYTHUAT" ? " selected" : "") + ">Kỹ thuật</option><option value='PHAPLY'" + (d.Nhom === "PHAPLY" ? " selected" : "") + ">Pháp lý</option></select></label>" +
                    "<label><span>Tự xếp</span><input name='TuXep' maxlength='500' value='" + A(d.TuXep || "") + "' placeholder='vd: PHIEUCHI;KTDK~hợp đồng'></label></div>", function ($f) {
                        var o = { Id: d.Id, Ten: $f.find("[name='Ten']").val(), ChaId: $f.find("[name='ChaId']").val(), ThuTu: +$f.find("[name='ThuTu']").val() || 0, Nhom: $f.find("[name='Nhom']").val(), TuXep: $f.find("[name='TuXep']").val() };
                        return api("dm-luu", o).then(function (r) { var id = (r.Bang[0][0].Id || "").toLowerCase(); var n = $.extend(st.dmMap[id] || {}, o, { Id: id, ChaId: (o.ChaId || "").toLowerCase() }); if (!st.dmMap[id]) st.dm.push(n); st.dmMap[id] = n; ve(); bao("Đã lưu danh mục."); }, function (m) { bao(m, true); return $.Deferred().reject(); });
                    });
            }
            $w.on("click", "[data-dm-them]", function () { sua(); });
            $w.on("click", "[data-dm-sua]", function () { sua(st.dmMap[this.getAttribute("data-dm-sua")]); });
            $w.on("click", "[data-dm-xoa]", function () {
                var id = this.getAttribute("data-dm-xoa"), d = st.dmMap[id];
                if (!confirm("Xoá danh mục «" + d.Ten + "»? Hồ sơ đang ở danh mục này trở về tự xếp (có lịch sử để phục hồi).")) return;
                api("dm-luu", { Id: id, Xoa: true }).then(function () { st.dm = st.dm.filter(function (x) { return x.Id !== id; }); delete st.dmMap[id]; ve(); bao("Đã xoá danh mục."); }, function (m) { bao(m, true); });
            });
            $w.on("click", "[data-hop='huy']", function () { w.close(); });
            ve(); w.center().open();
        }

        // ---------- lịch sử dự án ----------
        function lichSuDuAn() {
            var $w = $("<div class='khs-hop'><div class='khs-ls-da'><p class='khs-dang'>Đang tải...</p></div><div class='khs-hop-chan'><button type='button' class='btn' data-hop='huy'>Đóng</button></div></div>").appendTo("body");
            var w = $w.kendoWindow({ title: "Lịch sử thay đổi hồ sơ của dự án", modal: true, width: Math.min(640, window.innerWidth - 16), actions: ["Close"], close: function () { setTimeout(function () { w.destroy(); }, 0); } }).data("kendoWindow");
            w.center().open();
            $w.on("click", "[data-hop='huy']", function () { w.close(); });
            function nap() {
                api("ls", { DuAnId: st.duAn }).then(function (d) {
                    var ds = d.Bang[0] || [];
                    $w.find(".khs-ls-da").html(ds.length ? "<ol class='khs-ls'>" + ds.map(function (r) {
                        return "<li><div><b>" + E(r.ThaoTac) + "</b> · " + r.SoTep + " hồ sơ · " + E(r.Nguoi || "") + " · " + (window.kendo ? kendo.toString(kendo.parseDate(r.Luc), "dd/MM/yyyy HH:mm") : E(r.Luc)) + (r.DaPhucHoi ? " <small>(đã phục hồi)</small>" : "") + "</div>" +
                            (q.sua && !r.DaPhucHoi && r.ThaoTac !== "Thêm tệp" ? "<button type='button' class='btn khs-nut-nho' data-phuchoi='" + A(r.Lo) + "'><i class='fas fa-undo' aria-hidden='true'></i> Phục hồi lô</button>" : "") + "</li>";
                    }).join("") + "</ol>" : trong("Chưa có thay đổi."));
                }, function (m) { $w.find(".khs-ls-da").html(trong(m, true)); });
            }
            $w.on("click", "[data-phuchoi]", function () { phucHoi(this.getAttribute("data-phuchoi")).then(nap); });
            nap();
        }
        function phucHoi(lo) {
            if (!confirm("Phục hồi thông tin hồ sơ về như trước lần thay đổi này (cả lô)?")) return $.Deferred().reject();
            return api("phuchoi", { DuAnId: st.duAn, Lo: lo }).then(function () { bao("Đã phục hồi."); var k = st.xem && st.xem._k, tab = st.tabXem; return api("doc", { DuAnId: st.duAn }).then(function (d) { st.meta = {}; (d.Bang[1] || []).forEach(function (m) { if (m.DanhMucId) m.DanhMucId = m.DanhMucId.toLowerCase(); st.meta[m.Nguon + "|" + m.TepId.toLowerCase()] = m; }); st.goc = {}; (d.Bang[3] || []).forEach(function (g) { st.goc[g.Nguon + "|" + g.TepId.toLowerCase()] = g; }); gan(); veTatCa(); if (k && tim(k)) moXem(tim(k), tab); }); }, function (m) { bao(m, true); });
        }

        // ---------- menu ⋯ trên dòng ----------
        function menuDong(btn, x) {
            $(".khs-menu-dong").remove();
            var muc = [["xem", "fa-eye", "Xem"], ["tai", "fa-download", "Tải về"]];
            if (q.sua) muc.push(["sua", "fa-pen", "Sửa thông tin"], ["sao", "fa-star", x._m && x._m.QuanTrong ? "Bỏ quan trọng" : "Đánh dấu quan trọng"]);
            if (window.sbChiaSeTep) muc.push(["chiase", "fa-share-alt", "Chia sẻ"]);
            if (window.sbTepMoGoc) muc.push(["goc", "fa-external-link-alt", "Mở chức năng gốc"]);
            muc.push(["ls", "fa-history", "Lịch sử"]);
            var $m = $("<div class='khs-menu-dong dropdown-menu show' role='menu'>" + muc.map(function (m) { return "<button type='button' class='dropdown-item' role='menuitem' data-md='" + m[0] + "'><i class='fas " + m[1] + "' aria-hidden='true'></i> " + m[2] + "</button>"; }).join("") + "</div>").appendTo("body");
            var r = btn.getBoundingClientRect(); $m.css({ position: "fixed", top: Math.min(r.bottom + 4, window.innerHeight - $m.outerHeight() - 8), left: Math.max(8, r.right - $m.outerWidth()) });
            $m.find("button").first().trigger("focus");
            $m.on("click", "[data-md]", function () {
                var k = this.getAttribute("data-md"); $m.remove();
                if (k === "xem") moXem(x, "xem"); else if (k === "tai") taiVe(x); else if (k === "sua") suaMot(x); else if (k === "sao") datQuanTrong(x);
                else if (k === "chiase") window.sbChiaSeTep([x], { ten: x.Ten }); else if (k === "goc") window.sbTepMoGoc(x); else if (k === "ls") moXem(x, "ls");
            });
            setTimeout(function () { $(document).one("click.khsmd", function () { $m.remove(); }); }, 0);
            $m.on("keydown", function (e) { if (e.key === "Escape") { $m.remove(); btn.focus(); } });
        }

        // ---------- sự kiện ----------
        $g.on("click", ".khs-chip", function () { st.chip = this.getAttribute("data-chip"); st.trang = 1; veChip(); veCay(); veDs(); });
        $g.on("click", ".khs-mo", function (e) { e.stopPropagation(); var id = this.getAttribute("data-mo"); st.moCay[id] = st.moCay[id] === false; veCay(); });
        $g.on("click", ".khs-nut", function () { st.dmChon = this.getAttribute("data-dm") || ""; st.trang = 1; $g.find(".khs-cay").removeClass("mo").find(".khs-cay-bat").attr("aria-expanded", "false"); veCay(); veDs(); });
        $g.on("click", ".khs-cay-bat", function () { var mo = !$g.find(".khs-cay").hasClass("mo"); $g.find(".khs-cay").toggleClass("mo", mo); this.setAttribute("aria-expanded", String(mo)); });
        $g.on("keydown", ".khs-nut", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); $(this).trigger("click"); } });
        var hen; $g.on("input", ".khs-tim input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.tim = v.trim(); st.trang = 1; veCay(); veDs(); }, 200); });
        $g.on("change", ".khs-tg", function () { st.tg = this.value; st.trang = 1; veCay(); veDs(); });
        $g.on("change", ".khs-loai", function () { st.loai = this.value; st.trang = 1; veCay(); veDs(); });
        $g.on("change", ".khs-buoc", function () { st.buoc = this.value; st.trang = 1; veCay(); veDs(); });
        $g.on("change", ".khs-co", function () { st.coTrang = +this.value || 10; st.trang = 1; try { localStorage.setItem("sbKhoHsCo", st.coTrang); } catch (e) { } veDs(); });
        $g.on("click", "[data-trang]", function () { st.trang = +this.getAttribute("data-trang"); veDs(); $g.find(".khs-ds")[0].scrollTop = 0; });
        $g.on("click", "[data-kieu]", function () { st.kieu = this.getAttribute("data-kieu"); try { localStorage.setItem("sbKhoHsKieu", st.kieu); } catch (e) { } veDs(); });
        $g.on("change", "[data-chon]", function () { var k = this.getAttribute("data-chon"); if (this.checked) st.chon[k] = 1; else delete st.chon[k]; veHangLoat(); var $t = $g.find("[data-chon-trang]"); if ($t.length) $t.prop("checked", $g.find("[data-chon]").toArray().every(function (i) { return i.checked; })); });
        $g.on("change", "[data-chon-trang]", function () { var c = this.checked; $g.find("[data-chon]").each(function () { this.checked = c; var k = this.getAttribute("data-chon"); if (c) st.chon[k] = 1; else delete st.chon[k]; }); veHangLoat(); });
        $g.on("click", "[data-hl]", function () {
            var k = this.getAttribute("data-hl"), ds = chonDs();
            if (k === "bo") { st.chon = {}; veDs(); } else if (k === "sua") suaNhieu(ds);
            else if (k === "tai") ds.forEach(function (x, i) { setTimeout(function () { taiVe(x); }, i * 400); });
            else if (k === "chiase") window.sbChiaSeTep(ds, {});
        });
        $g.on("click", "[data-xem]", function (e) { e.stopPropagation(); var x = tim(this.getAttribute("data-xem")); if (x) moXem(x, "xem"); });
        $g.on("click", ".khs-bang tbody tr[data-k], .khs-the", function (e) { if ($(e.target).closest("button,input,a,label").length) return; var x = tim(this.getAttribute("data-k")); if (x) moXem(x); });
        $g.on("keydown", ".khs-the", function (e) { if (e.key === "Enter") { var x = tim(this.getAttribute("data-k")); if (x) moXem(x); } });
        $g.on("click", "[data-tai]", function () { var x = tim(this.getAttribute("data-tai")); if (x) taiVe(x); });
        $g.on("click", "[data-them]", function (e) { e.stopPropagation(); var x = tim(this.getAttribute("data-them")); if (x) menuDong(this, x); });
        $g.on("click", "[data-xem-dong]", dongXem);
        $g.on("click", "[data-xem-to]", function () { toXem(!$g.hasClass("xem-to")); });
        // kéo mép trái cột xem để rộng / hẹp; nhớ theo máy
        try { var rongNho = +localStorage.getItem("sbKhoHsRongXem"); if (rongNho >= 320) $g[0].style.setProperty("--khs-rong-xem", rongNho + "px"); } catch (e) { }
        $g.on("dblclick", ".khs-keo", function () { $g[0].style.removeProperty("--khs-rong-xem"); try { localStorage.removeItem("sbKhoHsRongXem"); } catch (e) { } });
        $g.on("pointerdown", ".khs-keo", function (e) {
            if (e.button !== 0) return; e.preventDefault();
            var x0 = e.clientX, w0 = $g.find(".khs-xem").outerWidth(), than = $g.find(".khs-than")[0], cay = $g.find(".khs-cay"), coLuoi = than && getComputedStyle(than).gridTemplateColumns.split(" ").length >= 3, han = Math.max(360, coLuoi ? than.clientWidth - cay.outerWidth() - 24 - 300 : window.innerWidth - 40), w = w0;
            $g.addClass("dang-keo");
            $(document).on("pointermove.khskeo", function (ev) {
                w = Math.round(Math.min(han, Math.max(320, w0 + (x0 - ev.clientX)))); $g[0].style.setProperty("--khs-rong-xem", w + "px");
            }).on("pointerup.khskeo pointercancel.khskeo", function () {
                $(document).off(".khskeo"); $g.removeClass("dang-keo"); try { localStorage.setItem("sbKhoHsRongXem", String(w)); } catch (e) { }
            });
        });
        $g.on("click", ".khs-xem-tab [data-tab]", function () { st.tabXem = this.getAttribute("data-tab"); veTabXem(); });
        $g.on("click", "[data-sua]", function () { var x = tim(this.getAttribute("data-sua")); if (x) suaMot(x); });
        $g.on("click", "[data-goc]", function () { var x = tim(this.getAttribute("data-goc")); if (x && window.sbTepMoGoc) window.sbTepMoGoc(x); });
        $g.on("click", ".khs-xem [data-phuchoi]", function () { phucHoi(this.getAttribute("data-phuchoi")); });
        $g.on("click", "[data-xc]", function () {
            var x = st.xem, k = this.getAttribute("data-xc"); if (!x) return;
            if (k === "tai") taiVe(x);
            else if (k === "in") { var u = urlTep(x, st.may), w = window.open(u, "_blank", "noopener"); if (!w) bao("Trình duyệt chặn cửa sổ mới — cho phép cửa sổ bật lên để in.", true); }
            else if (k === "to" && window.sbXemTepDs) { var ds = dsLoc(); window.sbXemTepDs(ds, Math.max(0, ds.indexOf(x)), { nguon: NGUON[x.Nguon] || "" }); }
        });
        $g.on("click", ".khs-menu [data-mk]", function (e) {
            var k = this.getAttribute("data-mk"); if (!st.duAn && k !== "hsc") return;
            if (st.tatCa && k === "lichsu") { bao("Chọn một dự án để xem lịch sử thay đổi.", true); e.preventDefault(); return; }
            if (k === "them") themHoSo(); else if (k === "danhmuc") cauHinhDm(); else if (k === "lichsu") lichSuDuAn(); else return;
            e.preventDefault();
        });
        // 13/12/2026 chủ dự án «không thấy phân trang» / «cuốn không được»: khung trang chính không cuộn → thân 3 cột cao đúng phần màn còn lại
        // (đáy cách 26px), danh sách / cây / cột xem tự cuộn bên trong, thanh phân trang luôn ở đáy cột danh sách. Điện thoại (≤991px) để trang cuộn như cũ.
        function vuaMan() {
            var than = $g.find(".khs-than")[0]; if (!than) return;
            if (window.innerWidth <= 991) { than.style.height = ""; return; }
            var top = than.getBoundingClientRect().top; than.style.height = Math.max(443, Math.round(window.innerHeight - top - 26)) + "px";
        }
        vuaMan(); setTimeout(vuaMan, 300); setTimeout(vuaMan, 1200);
        $(window).on("resize.khs", function () { clearTimeout(vuaMan.h); vuaMan.h = setTimeout(vuaMan, 120); });
        $(document).on("keydown.khs", function (e) { if (e.key === "Escape" && st.xem && !$(".k-window:visible, .xt:not(.xt--nhung), .khs-menu-dong").length) { if ($g.hasClass("xem-to")) toXem(false); else dongXem(); } });
    };
})(window.jQuery);

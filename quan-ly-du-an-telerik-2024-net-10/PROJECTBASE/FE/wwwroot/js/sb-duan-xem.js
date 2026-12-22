/* sb-duan-xem.js (06/12/2026) — popup XEM DỰ ÁN theo mẫu «Chi tiết dự án» của chủ dự án (6 ảnh mẫu):
   - SBDaXem.khoiTao(o)  thẻ tổng hợp (Giá trị HĐ · Chi phí kế hoạch · Chi phí thực tế · Tỷ lệ đã chi · Tiến độ · Hạn hoàn thành)
                         + số đếm trên tab + nạp tab khi bấm:
       · Kế hoạch   bảng hạng mục (nhóm việc của kế hoạch chi phí ↔ công việc cùng giai đoạn) + Gantt theo tuần / Danh sách / Theo tháng,
                    cơ cấu chi phí kế hoạch, dòng tiền kế hoạch theo tháng, các mốc kế hoạch
       · Công việc  tổng quan + so sánh giờ, phạm vi «Việc của tôi / Toàn bộ», lọc trạng thái / ưu tiên / giai đoạn, Danh sách · Timeline · Kanban,
                    công việc cần chú ý
       · Chi phí    cơ cấu thực tế, so sánh kế hoạch – thực tế theo nhóm, giải ngân lũy kế, danh sách chi phí theo dòng kế hoạch,
                    cảnh báo, đề nghị chờ duyệt, giao dịch gần đây, nút «Đăng ký chi phí» (popup SBDaXem.dangKy)
       · Báo cáo    báo cáo ngày / tuần / đột xuất (khối lượng, đánh giá, kiến nghị, ý kiến chỉ đạo, lịch sử) + Thống kê — sp_DUAN_BaoCaoTienDo mở rộng
       · Hồ sơ      danh sách giấy tờ + xem tệp ngay bên phải (sbXemTepDs vao), chuyển sang «Theo bộ hồ sơ» (sbHoSo sẵn có)
   Nguồn số liệu (KHÔNG thêm API BE / quyền / SQL):
       /ChiPhiDuAn/LaiLoApi/khcp-ds|khcp-nguon (sp_DUAN_KHCP_TheoDoi — cùng nguồn Lãi/lỗ, Điều hành), /QuanLyDuAn/TabXemKeHoach (proxy KeHoachChiPhi +
       Ghi nhận chi phí, QuanLyDuAnController.TabXem.cs), /QuanLyCongViec/GetListPhanViec (DuAnId), /TheoDoiDuAn/HoSo, /CongViecTrongGiaiDoan/GetCongViecGiaiDoan.
   Đăng ký chi phí ghi qua luồng SẴN CÓ /GhiNhanChiPhiThucTeDuAn/Post (+ /Home/UploadFile cho chứng từ) — trong kế hoạch: theo dòng kế hoạch;
   phát sinh: không dòng kế hoạch, bắt buộc lý do; «Gửi phê duyệt» = Chờ duyệt (0), «Đã chi» = 1. BE tự kiểm quyền từng màn.
   Màu theo theme-* (--primary-color…, --color-success…), icon không nền, nút ≥ 41px, không :has(). */
(function ($) {
    if (window.SBDaXem) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var N = function (v) { v = +v; return isFinite(v) ? v : 0; };
    function n0(v) { return Math.round(N(v)).toLocaleString("vi-VN"); }
    function nKL(v) { return N(v).toLocaleString("vi-VN", { maximumFractionDigits: 3 }); }   // [06/12 rà lỗi] khối lượng có số lẻ (0,5 ngày, 1,25 km…)
    function docSo(s) { s = String(s == null ? "" : s).replace(/\s/g, ""); if (!s) return 0; if (s.indexOf(",") >= 0) return N(s.replace(/\./g, "").replace(",", ".")); if (/^\d{1,3}(\.\d{3})+$/.test(s)) return N(s.replace(/\./g, "")); return N(s); }
    function trd(v, so) { return (N(v) / 1e6).toLocaleString("vi-VN", { minimumFractionDigits: so == null ? 2 : so, maximumFractionDigits: so == null ? 2 : so }); }
    function pt(v, so) { return N(v).toLocaleString("vi-VN", { minimumFractionDigits: so || 0, maximumFractionDigits: so == null ? 1 : so }) + "%"; }
    function ngayD(v) {
        if (!v) return null; if (v instanceof Date) return isNaN(v) ? null : v;
        var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(v); if (m) return new Date(+m[1], +m[2] - 1, +m[3]);
        var d = window.kendo ? kendo.parseDate(v) : new Date(v); return d && !isNaN(d) ? new Date(d.getFullYear(), d.getMonth(), d.getDate()) : null;
    }
    function dd(d) { d = ngayD(d); return d ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear() : ""; }
    function dm(d) { d = ngayD(d); return d ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) : "—"; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function homNay() { var d = new Date(); return new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
    function soNgay(a, b) { return Math.round((b - a) / 864e5); }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function tuanSo(d) { var t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate())), w = t.getUTCDay() || 7; t.setUTCDate(t.getUTCDate() + 4 - w); var y = new Date(Date.UTC(t.getUTCFullYear(), 0, 1)); return Math.ceil(((t - y) / 864e5 + 1) / 7); }
    function namTuan(d) { var t = dauTuan(d); t.setDate(t.getDate() + 3); return t.getFullYear(); }   // năm ISO (theo thứ Năm)
    function nhanTuan(d) { return tuanSo(d) + "/" + namTuan(d); }
    function dauTuan(d) { var x = new Date(d), w = x.getDay() || 7; x.setDate(x.getDate() - w + 1); return x; }
    function goiKhcp(ten, data) {
        return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/" + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Không đọc được số liệu chi phí.").promise(); },
                function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }
    function json(url, data, get) {
        return $.ajax({ url: url, type: get ? "GET" : "POST", data: data, dataType: "json", global: false, cache: false })
            .then(function (r) {
                if (r && r.Errors) return $.Deferred().reject(typeof r.Errors === "string" ? r.Errors : "Không đọc được dữ liệu.").promise();
                if (r && r.IsSuccess === false) return $.Deferred().reject(r.Message || "Không đọc được dữ liệu.").promise();
                return r && r.IsSuccess === true ? r.Data : r;
            }, function (x) { return $.Deferred().reject(x && x.status === 403 ? "Bạn chưa có quyền xem phần này." : "Không kết nối được máy chủ.").promise(); });
    }
    var TRONG = function (t, icon) { return "<div class='dax-trong'><i class='fas fa-" + (icon || "inbox") + "' aria-hidden='true'></i><span>" + E(t) + "</span></div>"; };
    var DANG = function (t) { return "<div class='dax-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i><span>" + E(t || "Đang tải…") + "</span></div>"; };
    var MAU = ["var(--primary-color)", "var(--color-success, #2e9d5b)", "var(--color-warning, #e0a100)", "var(--color-info, #1f8fb8)", "var(--color-danger, #d9534f)", "var(--primary-color-dark, #164a7a)", "var(--color-success-text, #1e6b3c)", "var(--color-warning-text, #8a5a00)"];

    /* ---------------- CSS (một lần) ---------------- */
    var daCss = false;
    function css() {
        if (daCss) return; daCss = true;
        var c = [
            ".dax-kpi{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:12px;margin:0 0 14px}",
            ".dax-the{display:flex;align-items:center;gap:12px;min-width:0;background:var(--bg-card, #fff);border:1px solid rgba(0,0,0,.08);border-radius:var(--sb-bo-khung,10px);padding:12px 14px;box-shadow:0 1px 3px rgba(0,0,0,.04)}",
            ".dax-the>i{font-size:26px;color:var(--primary-color);flex:0 0 auto;width:34px;text-align:center}",
            ".dax-the .dax-tg{min-width:0;flex:1 1 auto}.dax-the small{display:block;color:var(--text-muted, #6c757d);font-size:12.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".dax-the b{display:block;font-size:20px;line-height:1.25;color:var(--primary-color-ink,#1d2b3a);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".dax-the em{font-style:normal;font-size:12px;color:var(--text-muted, #6c757d);display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".dax-the em.is-tot{color:var(--color-success,#2e9d5b);font-weight:600}.dax-the em.is-xau{color:var(--color-danger,#d9534f);font-weight:600}",
            ".dax-vong{--p:0;flex:0 0 auto;width:52px;height:52px;border-radius:50%;display:grid;place-items:center;background:conic-gradient(var(--vm,var(--color-success,#2e9d5b)) calc(var(--p)*1%),rgba(0,0,0,.08) 0)}",
            ".dax-vong span{width:40px;height:40px;border-radius:50%;background:var(--bg-card, #fff);display:grid;place-items:center;font-size:11.5px;font-weight:700}",
            "@media (max-width:1599.98px){.dax-kpi{grid-template-columns:repeat(4,minmax(0,1fr))}.dax-kpi>:nth-child(7){grid-column:span 2}}",
            "@media (max-width:767.98px){.dax-kpi{grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}.dax-the{padding:10px;gap:8px}.dax-the>i{font-size:20px;width:24px}.dax-the b{font-size:16px}.dax-vong{width:44px;height:44px}.dax-vong span{width:34px;height:34px;font-size:10.5px}}",
            /* khung chung */
            ".dax-hop{background:var(--bg-card, #fff);border:1px solid rgba(0,0,0,.08);border-radius:var(--sb-bo-khung,10px);margin-bottom:12px;min-width:0}",
            ".dax-dau{display:flex;align-items:center;flex-wrap:wrap;gap:8px;padding:10px 12px;border-bottom:1px solid rgba(0,0,0,.06)}",
            ".dax-dau h3{font-size:15.5px;font-weight:700;margin:0;flex:1 1 auto;min-width:200px;color:var(--primary-color-ink,#1d2b3a)}.dax-dau h3 i{color:var(--primary-color);margin-right:8px}",
            ".dax-dau h3 small{font-weight:400;color:var(--text-muted, #6c757d);font-size:12.5px;margin-left:6px}",
            ".dax-nut{display:flex;flex-wrap:wrap;gap:8px;align-items:center}",
            ".dax-nut .btn{min-height:41px;min-width:max-content;white-space:nowrap}",
            ".dax-gat{display:inline-flex;background:var(--primary-color-soft,#eef3f9);border-radius:var(--sb-bo-o,8px);padding:3px;gap:2px;flex:0 0 auto}",
            ".dax-gat button{border:0;background:transparent;border-radius:6px;min-height:35px;padding:0 12px;font-size:13px;color:var(--color-label, #495057);white-space:nowrap;min-width:max-content}",
            ".dax-gat button[aria-pressed='true']{background:var(--bg-card, #fff);color:var(--primary-color);font-weight:600;box-shadow:0 1px 2px rgba(0,0,0,.1)}",
            ".dax-than{padding:10px 12px}.dax-trong{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;color:var(--text-muted, #6c757d);padding:34px 12px;text-align:center}.dax-trong i{font-size:22px;color:var(--primary-color)}",
            ".dax-luoi3{display:grid;grid-template-columns:1fr 1fr 1fr;gap:12px}.dax-luoi2{display:grid;grid-template-columns:1fr 1fr;gap:12px}",
            "@media (max-width:1199.98px){.dax-luoi3{grid-template-columns:1fr 1fr}}@media (max-width:767.98px){.dax-luoi3,.dax-luoi2{grid-template-columns:1fr}}",
            /* bảng + Gantt */
            ".dax-cuon{overflow:auto;max-width:100%}",
            ".dax-bang{width:100%;border-collapse:separate;border-spacing:0;font-size:13px}",
            ".dax-bang th{position:sticky;top:0;background:var(--primary-color-soft,#eef3f9);color:var(--text-main, #3c4b5c);font-weight:600;padding:7px 8px;border-bottom:1px solid rgba(0,0,0,.08);white-space:nowrap;z-index:1;text-align:left}",
            ".dax-bang td{padding:6px 8px;border-bottom:1px solid rgba(0,0,0,.05);vertical-align:middle}",
            ".dax-bang .so{text-align:right;white-space:nowrap}.dax-bang .giua{text-align:center;white-space:nowrap}",
            ".dax-bang tr.dax-nhom td{font-weight:700;background:rgba(0,0,0,.015)}.dax-bang tr.dax-con td:nth-child(2){padding-left:30px;color:var(--color-label, #495057)}",
            ".dax-bang tr.dax-tong td{font-weight:700;background:var(--primary-color-soft,#eef3f9);border-top:1px solid rgba(0,0,0,.08)}",
            ".dax-bang tr[data-dax-mo]{cursor:pointer}.dax-bang tr[data-dax-mo]:hover td{background:rgba(0,0,0,.025)}",
            ".dax-bang .dax-ten{min-width:220px}",
            ".dax-mo{border:0;background:transparent;width:24px;min-height:24px;padding:0;color:var(--text-muted, #6c757d)}",
            ".dax-chip{display:inline-flex;align-items:center;gap:4px;border-radius:999px;padding:2px 9px;font-size:12px;font-weight:600;white-space:nowrap;background:rgba(0,0,0,.06);color:var(--color-label, #495057)}",
            ".dax-chip[data-t='ok']{background:var(--color-success-bg,#e6f4ea);color:var(--color-success-text,#1e6b3c)}",
            ".dax-chip[data-t='warn']{background:var(--color-warning-bg,#fff4d6);color:var(--color-warning-text,#8a5a00)}",
            ".dax-chip[data-t='bad']{background:var(--color-danger-bg,#fdeaea);color:var(--color-danger-text,#a12a2a)}",
            ".dax-chip[data-t='info']{background:var(--primary-color-soft,#eef3f9);color:var(--primary-color)}",
            ".dax-nguoi{display:inline-flex;align-items:center;gap:6px;white-space:nowrap}.dax-nguoi i{color:var(--primary-color)}",
            ".dax-anh{width:22px;height:22px;border-radius:50%;object-fit:cover;flex:0 0 auto}",
            ".dax-gantt{position:relative;min-width:420px;height:22px}",
            ".dax-gantt .dax-thanh{position:absolute;top:4px;height:14px;border-radius:7px;background:var(--primary-color);opacity:.9;min-width:6px;color:#fff;font-size:10.5px;line-height:14px;padding:0 6px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".dax-gantt .dax-thanh[data-t='ok']{background:var(--color-success,#2e9d5b)}.dax-gantt .dax-thanh[data-t='bad']{background:var(--color-danger,#d9534f)}.dax-gantt .dax-thanh[data-t='mute']{background:#8e7cc3}",
            ".dax-gantt .dax-thanh u{position:absolute;left:0;top:0;bottom:0;background:rgba(255,255,255,.28);text-decoration:none}",
            ".dax-gtd{display:flex;min-width:420px;font-size:11px;color:var(--text-muted, #6c757d)}.dax-gtd span{flex:1 1 0;text-align:center;border-left:1px solid rgba(0,0,0,.06);white-space:nowrap;overflow:hidden}",
            ".dax-gtd.dax-thang span{font-weight:600;color:var(--text-main, #3c4b5c)}",
            ".dax-vach{position:absolute;top:0;bottom:0;width:0;border-left:2px dashed var(--color-danger,#d9534f);pointer-events:none}.dax-vach.dax-nay{border-left-color:var(--primary-color)}",
            "td.dax-gcot{position:relative;padding:0 6px!important;min-width:440px}",
            ".dax-chu{display:flex;flex-wrap:wrap;gap:14px;align-items:center;padding:8px 12px;font-size:12.5px;color:var(--color-label, #495057);border-top:1px solid rgba(0,0,0,.06)}",
            ".dax-chu i.dax-o{display:inline-block;width:12px;height:12px;border-radius:3px;margin-right:6px;vertical-align:-1px}",
            ".dax-chu .dax-day{margin-left:auto;display:flex;gap:16px;flex-wrap:wrap}",
            /* biểu đồ */
            ".dax-tron{display:flex;align-items:center;gap:16px;flex-wrap:wrap}.dax-tron svg{flex:0 0 auto}",
            ".dax-tron ul{list-style:none;padding:0;margin:0;flex:1 1 220px;min-width:0;font-size:13px}",
            ".dax-tron li{display:grid;grid-template-columns:14px minmax(0,1fr) auto 52px;gap:8px;align-items:center;padding:4px 0;border-bottom:1px dashed rgba(0,0,0,.06)}",
            ".dax-tron li span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.dax-tron li i{width:12px;height:12px;border-radius:3px;display:inline-block}",
            ".dax-tron li b,.dax-tron li em{text-align:right;font-style:normal;white-space:nowrap}",
            ".dax-cot{display:flex;align-items:flex-end;gap:10px;height:190px;padding:18px 4px 0;border-bottom:1px solid rgba(0,0,0,.12)}",
            ".dax-cot>div{flex:1 1 0;display:flex;align-items:flex-end;justify-content:center;gap:4px;height:100%;min-width:0;position:relative}",
            ".dax-cot u{display:block;width:min(46px,40%);background:var(--primary-color);border-radius:6px 6px 0 0;position:relative;text-decoration:none}",
            ".dax-cot u.dax-tt{background:var(--color-success,#2e9d5b)}",
            ".dax-cot u b{position:absolute;top:-17px;left:50%;transform:translateX(-50%);font-size:11px;white-space:nowrap;color:var(--text-main, #3c4b5c)}",
            ".dax-cotnhan{display:flex;gap:10px;padding:4px 4px 0;font-size:12px;color:var(--text-muted, #6c757d)}.dax-cotnhan span{flex:1 1 0;text-align:center;white-space:nowrap;overflow:hidden}",
            ".dax-moc{list-style:none;margin:0;padding:0}.dax-moc li{display:flex;align-items:center;gap:10px;padding:7px 0;border-bottom:1px dashed rgba(0,0,0,.06);font-size:13px}",
            ".dax-moc li i{font-size:16px;color:var(--text-muted, #adb5bd)}.dax-moc li i.is-tot{color:var(--color-success,#2e9d5b)}.dax-moc li span{flex:1 1 auto;min-width:0}.dax-moc li b{font-weight:600;white-space:nowrap}",
            ".dax-tongket{margin-top:10px;background:var(--color-warning-bg,#fff4d6);border-radius:8px;padding:10px 12px;font-weight:700;display:flex;gap:8px;align-items:center}",
            /* thẻ nhỏ + lọc */
            ".dax-dem{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px}",
            ".dax-dem button{display:flex;align-items:center;gap:10px;border:1px solid rgba(0,0,0,.08);background:var(--bg-card, #fff);border-radius:8px;padding:10px;text-align:left;min-height:41px;min-width:0}",
            ".dax-dem button[aria-pressed='true']{border-color:var(--primary-color);box-shadow:0 0 0 2px var(--primary-color-soft,#eef3f9)}",
            ".dax-dem button i{font-size:20px;color:var(--primary-color)}.dax-dem button b{display:block;font-size:19px;line-height:1.1}.dax-dem button small{color:var(--text-muted, #6c757d);font-size:12px;white-space:nowrap}",
            ".dax-dem button.is-xau i,.dax-dem button.is-xau b{color:var(--color-danger,#d9534f)}.dax-dem button.is-tot i{color:var(--color-success,#2e9d5b)}",
            "@media (max-width:767.98px){.dax-dem{grid-template-columns:repeat(2,minmax(0,1fr))}}",
            ".dax-loc{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:10px 12px}",
            ".dax-loc input[type=search],.dax-loc select,.dax-loc input[type=date]{min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px;background:var(--bg-card, #fff);font-size:13.5px;min-width:0}",
            ".dax-loc input[type=search]{flex:1 1 220px}.dax-loc select{flex:0 1 180px}",
            ".dax-pham{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:10px 12px 0;font-size:13px;color:var(--text-muted, #6c757d)}",
            ".dax-canh{display:flex;flex-wrap:wrap;gap:10px 22px;padding:10px 12px;font-size:13.5px}.dax-canh button{border:0;background:transparent;padding:0;min-height:32px;color:inherit;text-align:left}",
            ".dax-canh button i{margin-right:6px}.dax-canh .is-xau i{color:var(--color-danger,#d9534f)}.dax-canh .is-vua i{color:var(--primary-color)}.dax-canh .is-tot i{color:var(--color-success,#2e9d5b)}",
            ".dax-o3{display:grid;grid-template-columns:1.2fr 1fr 1fr;gap:12px}@media (max-width:991.98px){.dax-o3{grid-template-columns:1fr}}",
            ".dax-hop.dax-do{border-color:var(--color-danger-bg,#fdeaea);background:linear-gradient(0deg,#fff,#fff),var(--color-danger-bg,#fdeaea)}",
            ".dax-ds{list-style:none;margin:0;padding:6px 12px 10px}.dax-ds li{display:flex;gap:8px;align-items:center;padding:6px 0;font-size:13px;border-bottom:1px dashed rgba(0,0,0,.06)}",
            ".dax-ds li span{flex:1 1 auto;min-width:0}.dax-ds li b{white-space:nowrap}.dax-ds li a,.dax-ds li button.btn-link{white-space:nowrap}",
            ".dax-kanban{display:grid;grid-template-columns:repeat(5,minmax(200px,1fr));gap:10px;overflow-x:auto;padding:10px 12px}",
            ".dax-kanban section{background:var(--primary-color-soft,#eef3f9);border-radius:8px;padding:8px;min-height:120px}.dax-kanban h4{font-size:13px;font-weight:700;margin:2px 4px 8px}",
            ".dax-kanban article{background:var(--bg-card, #fff);border-radius:8px;padding:8px 10px;margin-bottom:8px;font-size:12.5px;box-shadow:0 1px 2px rgba(0,0,0,.06)}.dax-kanban article b{display:block;font-size:13px;margin-bottom:4px}",
            ".dax-chitiet td{background:rgba(0,0,0,.015);font-size:12.5px;color:var(--color-label, #495057)}",
            /* hồ sơ */
            ".dax-hs{display:grid;grid-template-columns:minmax(0,1fr) 380px;gap:12px}@media (max-width:1199.98px){.dax-hs{grid-template-columns:1fr}}",
            ".dax-xem{min-height:420px;display:flex;flex-direction:column}.dax-xem .dax-xemvao{flex:1 1 auto;min-height:360px;position:relative;overflow:hidden;border-radius:0 0 10px 10px}",
            ".dax-ttin{list-style:none;margin:0;padding:8px 12px 12px;font-size:13px}.dax-ttin li{display:flex;gap:8px;padding:4px 0}.dax-ttin li span{color:var(--text-muted, #6c757d);min-width:110px}",
            ".dax-bang tr.dax-chon td{background:var(--primary-color-soft,#eef3f9)}",
            ".dax-phantrang{display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between;padding:8px 12px;font-size:12.5px;color:var(--text-muted, #6c757d);border-top:1px solid rgba(0,0,0,.06)}",
            ".dax-ma{font-weight:600;color:var(--primary-color);white-space:nowrap}",
            /* phóng to */
            ".dax-phongto{position:fixed!important;inset:8px;z-index:12000;overflow:auto;margin:0!important;box-shadow:0 10px 40px rgba(0,0,0,.25)}",
            /* popup Đăng ký chi phí */
            ".dax-nen{position:fixed;inset:0;background:rgba(20,30,45,.45);z-index:100050;display:flex;align-items:center;justify-content:center;padding:16px}",
            ".dax-cs{background:var(--sb-nen-trang,#f6f8fb);border-radius:12px;width:min(1180px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;overflow:hidden;box-shadow:0 18px 50px rgba(0,0,0,.3)}",
            ".dax-csdau{display:flex;align-items:center;gap:12px;padding:12px 16px;background:var(--primary-color);color:var(--primary-color-contrast,#fff)}",
            ".dax-csdau h2{font-size:18px;font-weight:700;margin:0;flex:1 1 auto}.dax-csdau h2 i{margin-right:10px}",
            ".dax-csdong{border:0;background:transparent;color:inherit;width:41px;height:41px;font-size:20px;border-radius:8px}.dax-csdong:hover{background:rgba(255,255,255,.15)}",
            ".dax-csthan{overflow:auto;padding:14px 16px;display:grid;grid-template-columns:minmax(0,1fr) 360px;gap:14px}",
            "@media (max-width:991.98px){.dax-csthan{grid-template-columns:minmax(0,1fr);flex:1 1 auto}.dax-nen{padding:0}.dax-cs{max-height:100vh;height:100%;width:100%!important;max-width:none!important;border-radius:0}}",
            ".dax-csda{display:flex;align-items:center;gap:12px;margin-bottom:12px}.dax-csda>i{font-size:30px;color:var(--primary-color)}.dax-csda b{display:block;font-size:17px}.dax-csda small{color:var(--text-muted, #6c757d)}",
            ".dax-buoc{background:var(--bg-card, #fff);border:1px solid rgba(0,0,0,.08);border-radius:10px;padding:10px 12px;margin-bottom:12px}",
            ".dax-buoc h4{font-size:15px;font-weight:700;margin:0 0 10px;display:flex;align-items:center;gap:8px}",
            ".dax-buoc h4 span{width:24px;height:24px;border-radius:50%;background:var(--primary-color);color:#fff;display:inline-grid;place-items:center;font-size:12.5px}",
            ".dax-o{display:grid;gap:10px;grid-template-columns:minmax(0,1fr)}.dax-o>*,.dax-csthan>*{min-width:0}.dax-o.c2{grid-template-columns:1fr 1fr}.dax-o.c4{grid-template-columns:repeat(4,minmax(0,1fr))}.dax-o.c5{grid-template-columns:1fr 1fr 1fr 1fr 1.1fr}",
            "@media (max-width:767.98px){.dax-o.c2,.dax-o.c4,.dax-o.c5{grid-template-columns:minmax(0,1fr) minmax(0,1fr)}}","@media (max-width:575.98px){.dax-o.dax-o-hep{grid-template-columns:minmax(0,1fr)}}",
            ".dax-o label{display:block;font-size:12.5px;font-weight:600;color:var(--color-label, #495057);margin:0 0 4px}.dax-o label em{color:var(--color-danger,#d9534f);font-style:normal}",
            ".dax-o input,.dax-o select,.dax-o textarea{width:100%;min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:6px 10px;background:var(--bg-card, #fff);font-size:14px}",
            ".dax-o .dax-loai input,.dax-dg input{width:auto;min-height:0;margin:0;flex:0 0 auto}.dax-loai label{white-space:nowrap}",".dax-o .k-widget,.dax-o .k-dropdown,.dax-o .k-datepicker,.dax-o .k-dropdownlist{width:100%!important}",".dax-o input[readonly]{background:var(--primary-color-soft,#eef3f9);font-weight:700;color:var(--primary-color);text-align:right}",
            ".dax-loai{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin-bottom:10px}.dax-loai>span{font-size:12.5px;font-weight:600;color:var(--color-label, #495057);margin-right:4px}",
            ".dax-loai label{display:inline-flex;align-items:center;gap:8px;border:1px solid var(--border-color-second, #ced4da);border-radius:999px;padding:0 14px;min-height:41px;cursor:pointer;margin:0;background:var(--bg-card, #fff)}",
            ".dax-loai label.is-chon{border-color:var(--primary-color);box-shadow:0 0 0 2px var(--primary-color-soft,#eef3f9);font-weight:600}",
            ".dax-doi{display:grid;grid-template-columns:1fr 1fr 150px;gap:10px}@media (max-width:767.98px){.dax-doi{grid-template-columns:1fr}}",
            ".dax-doi>div{background:var(--primary-color-soft,#eef3f9);border-radius:8px;padding:8px 10px;font-size:12.5px}.dax-doi>div b{display:block;font-size:13px;margin-bottom:2px}",
            ".dax-doi>div.is-tot{background:var(--color-success-bg,#e6f4ea);color:var(--color-success-text,#1e6b3c)}.dax-doi>div.is-xau{background:var(--color-danger-bg,#fdeaea);color:var(--color-danger-text,#a12a2a)}",
            ".dax-tep{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.dax-tep span{display:inline-flex;align-items:center;gap:8px;border:1px solid rgba(0,0,0,.1);border-radius:8px;padding:0 4px 0 10px;min-height:41px;background:var(--bg-card, #fff);font-size:13px;max-width:100%}",
            ".dax-tep span small{color:var(--text-muted, #6c757d)}.dax-tep span button{border:0;background:transparent;width:32px;min-height:32px;color:var(--text-muted, #6c757d)}",
            ".dax-tep .dax-them{border:1px dashed var(--primary-color);color:var(--primary-color);background:var(--bg-card, #fff);border-radius:8px;min-height:41px;padding:0 14px}",
            ".dax-ns{list-style:none;margin:0;padding:0;font-size:13.5px}.dax-ns li{display:flex;justify-content:space-between;gap:8px;padding:6px 0;border-bottom:1px dashed rgba(0,0,0,.06)}",
            ".dax-ns li.is-dam{font-weight:700}.dax-ns li.is-vang{background:var(--color-warning-bg,#fff4d6);margin:0 -8px;padding:6px 8px;border-radius:6px}",
            ".dax-ns li.is-con b{color:var(--color-success,#2e9d5b)}.dax-ns li.is-am b{color:var(--color-danger,#d9534f)}",
            ".dax-thanhns{height:20px;border-radius:999px;background:rgba(0,0,0,.08);overflow:hidden;margin-top:6px}.dax-thanhns u{display:block;height:100%;background:var(--primary-color);color:#fff;font-size:11.5px;text-decoration:none;text-align:center;line-height:20px;min-width:34px}",
            ".dax-kiem{list-style:none;margin:0;padding:0;font-size:13.5px}.dax-kiem li{padding:5px 0;display:flex;gap:8px}.dax-kiem li i{margin-top:3px;color:var(--color-success,#2e9d5b)}.dax-kiem li.is-xau i{color:var(--color-danger,#d9534f)}.dax-kiem li.is-vua i{color:var(--color-warning,#e0a100)}",
            ".dax-qt{list-style:none;margin:0;padding:0}.dax-qt li{display:flex;gap:12px;position:relative;padding:0 0 16px}.dax-qt li:before{content:'';position:absolute;left:13px;top:28px;bottom:2px;border-left:2px solid rgba(0,0,0,.1)}.dax-qt li:last-child:before{display:none}",
            ".dax-qt li>i{width:28px;height:28px;border-radius:50%;border:2px solid var(--border-color-second, #ced4da);display:grid;place-items:center;flex:0 0 auto;background:var(--bg-card, #fff);color:#fff;font-size:12px}.dax-qt li>i.is-xong{background:var(--primary-color);border-color:var(--primary-color)}",
            ".dax-qt li b{display:block;font-size:13.5px}.dax-qt li small{color:var(--text-muted, #6c757d)}",
            ".dax-cscuoi{display:flex;justify-content:flex-end;gap:10px;padding:12px 16px;border-top:1px solid rgba(0,0,0,.08);background:var(--bg-card, #fff)}.dax-cscuoi .btn{min-height:41px;min-width:max-content;padding:0 18px}",
            "@media (max-width:767.98px){.dax-cscuoi{flex-wrap:wrap;gap:8px;padding:10px}.dax-cscuoi .btn{flex:1 1 max-content}.dax-the{gap:8px;padding:10px}.dax-the>i{font-size:20px;width:24px}.dax-the small,.dax-the em{white-space:normal;overflow:visible}}"
        ].join("");
        $("<style id='sbDaXemCss'>").text(c).appendTo("head");
    }

    /* ---------------- popup khung chung (✕ · Esc · bấm nền) ---------------- */
    function cuaSo(tieuDe, icon) {
        css();
        var id = "dx" + Math.random().toString(36).slice(2);
        var $m = $("<div class='dax-nen' role='dialog' aria-modal='true'><div class='dax-cs'><div class='dax-csdau'><h2><i class='fas fa-" + (icon || "coins") + "' aria-hidden='true'></i>" + E(tieuDe) +
            "</h2><button type='button' class='dax-csdong' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times'></i></button></div><div class='dax-csthan'></div><div class='dax-cscuoi'></div></div></div>").appendTo("body");
        function dong() { $m.remove(); $(document).off("keydown." + id); }
        $m.on("mousedown", function (e) { if (e.target === this) dong(); });
        $m.find(".dax-csdong").on("click", dong);
        $(document).on("keydown." + id, function (e) { if (e.key === "Escape" && $m.is($(".dax-nen").last())) { e.stopPropagation(); dong(); } });
        return { $m: $m, $t: $m.find(".dax-csthan"), $c: $m.find(".dax-cscuoi"), dong: dong };
    }

    /* ---------------- vẽ biểu đồ nhỏ ---------------- */
    function donut(ds, tong, giua, phu) {
        var r = 52, C = 2 * Math.PI * r, da = 0, s = "<svg width='150' height='150' viewBox='0 0 150 150' role='img' aria-label='" + E(giua + " " + phu) + "'><circle cx='75' cy='75' r='" + r + "' fill='none' stroke='rgba(0,0,0,.07)' stroke-width='20'/>";
        ds.forEach(function (x, i) {
            if (!tong || x.v <= 0) return; var l = x.v / tong * C;
            s += "<circle cx='75' cy='75' r='" + r + "' fill='none' stroke='" + MAU[i % MAU.length] + "' stroke-width='20' stroke-dasharray='" + l.toFixed(2) + " " + (C - l).toFixed(2) + "' stroke-dashoffset='" + (-da).toFixed(2) + "' transform='rotate(-90 75 75)'/>"; da += l;
        });
        return s + "<text x='75' y='72' text-anchor='middle' font-size='19' font-weight='700' fill='currentColor'>" + E(giua) + "</text><text x='75' y='92' text-anchor='middle' font-size='11' fill='#6c757d'>" + E(phu) + "</text></svg>";
    }
    function bangTron(ds, tong, giua, phu, chanCot) {
        return "<div class='dax-tron'>" + donut(ds, tong, giua, phu) + "<ul>" + ds.map(function (x, i) {
            return "<li><i style='background:" + MAU[i % MAU.length] + "'></i><span title='" + E(x.t) + "'>" + E(x.t) + "</span><b>" + trd(x.v) + "</b><em>" + (tong ? pt(x.v * 100 / tong) : "—") + "</em></li>";
        }).join("") + (chanCot ? "<li style='font-weight:700'><i></i><span>" + E(chanCot) + "</span><b>" + trd(tong) + "</b><em>100%</em></li>" : "") + "</ul></div>";
    }
    function cot(ds, coTT) {   // ds: [{t, kh, tt}]
        var max = Math.max.apply(null, ds.map(function (x) { return Math.max(N(x.kh), coTT ? N(x.tt) : 0); }).concat([1]));
        return "<div class='dax-cot'>" + ds.map(function (x) {
            return "<div><u style='height:" + Math.max(2, N(x.kh) / max * 88).toFixed(1) + "%' title='Kế hoạch " + trd(x.kh) + " trđ'><b>" + trd(x.kh, 1) + "</b></u>" +
                (coTT ? "<u class='dax-tt' style='height:" + Math.max(2, N(x.tt) / max * 88).toFixed(1) + "%' title='Thực tế " + trd(x.tt) + " trđ'><b>" + trd(x.tt, 1) + "</b></u>" : "") + "</div>";
        }).join("") + "</div><div class='dax-cotnhan'>" + ds.map(function (x) { return "<span>" + E(x.t) + "</span>"; }).join("") + "</div>";
    }

    /* ---------------- dữ liệu (nạp một lần, dùng chung các tab) ---------------- */
    function Bo(o) {
        var nho = {};
        function mot(k, f) { if (!nho[k]) { nho[k] = f(); nho[k].fail(function () { delete nho[k]; }); } return nho[k]; }
        return {
            xoa: function () { nho = {}; },
            tq: function () { return mot("tq", function () { return goiKhcp("khcp-ds", { DuAnId: o.duAnId }).then(function (r) { return ((r && r.DuAn) || []).filter(function (x) { return String(x.DuAnId).toLowerCase() === String(o.duAnId).toLowerCase(); })[0] || null; }); }); },
            kh: function () { return mot("kh", function () { return json("/QuanLyDuAn/TabXemKeHoach", { id: o.duAnId }); }); },
            cv: function () {
                return mot("cv", function () {
                    return json("/QuanLyCongViec/GetListPhanViec", { page: 1, pageSize: 500, DuAnId: o.duAnId, TrangThaiId: 0 }).then(function (r) { return (r && (r.Data || r.data)) || []; });
                });
            },
            nguon: function () { return mot("nguon", function () { return goiKhcp("khcp-nguon", { DuAnId: o.duAnId }); }); },
            hs: function () { return mot("hs", function () { return json("/TheoDoiDuAn/HoSo", { id: o.duAnId }, true); }); },
            nhom: function () { return mot("nhom", function () { return json("/CongViecTrongGiaiDoan/GetCongViecGiaiDoan", {}, true).then(function (r) { return $.isArray(r) ? r : (r && r.Data) || []; }); }); }
        };
    }

    /* Hạng mục kế hoạch = nhóm việc của kế hoạch chi phí, ghép với công việc cùng giai đoạn (CongViecGiaiDoanId / tên) */
    function hangMuc(kh, cv) {
        var ct = (kh && kh.KeHoach && kh.KeHoach.ChiTiet) || [], m = {}, ds = [];
        function lay(id, ten, sx) {
            var k = id ? String(id).toLowerCase() : "t:" + chuan(ten);
            if (!m[k]) { m[k] = { id: id, ten: ten || "Chưa phân nhóm", sx: sx == null ? 999 : sx, dong: [], viec: [], kh: 0 }; ds.push(m[k]); }
            return m[k];
        }
        ct.forEach(function (x) { var h = lay(x.NhomViecId, x.TenNhomViec, x.NhomViecSort); h.dong.push(x); h.kh += N(x.ThanhTien); });
        (cv || []).forEach(function (v) {
            var k = v.CongViecGiaiDoanId ? String(v.CongViecGiaiDoanId).toLowerCase() : null, h = k && m[k];
            if (!h && v.CongViecGiaiDoan) h = m["t:" + chuan(v.CongViecGiaiDoan)] || ds.filter(function (y) { return chuan(y.ten) === chuan(v.CongViecGiaiDoan); })[0];
            if (!h) h = lay(v.CongViecGiaiDoanId, v.CongViecGiaiDoan || v.GiaiDoan || "Công việc khác", 900);
            h.viec.push(v);
        });
        ds.forEach(function (h) {
            var bd = null, kt = null, gio = 0, td = 0, nguoi = {};
            h.viec.forEach(function (v) {
                var a = ngayD(v.DuKienTuNgay || v.NgayBatDau || v.ThucTeTuNgay), b = ngayD(v.DuKienDenNgay || v.ThucTeDenNgay);
                if (a && (!bd || a < bd)) bd = a; if (b && (!kt || b > kt)) kt = b;
                var w = Math.max(N(v.GioCongDuKien), 1); gio += w; td += w * (v.TrangThaiId === 6 ? 100 : N(v.TienDo));
                if (v.NguoiThucHien) nguoi[v.NguoiThucHien] = (nguoi[v.NguoiThucHien] || 0) + 1;
            });
            h.bd = bd; h.kt = kt; h.tienDo = h.viec.length ? td / gio : null;
            h.phuTrach = Object.keys(nguoi).sort(function (a, b) { return nguoi[b] - nguoi[a]; })[0] || "";
        });
        ds.sort(function (a, b) { return (a.sx - b.sx) || ((a.bd || 0) - (b.bd || 0)); });
        return ds;
    }
    function trangThaiTD(td, kt) {
        if (td == null) return ["Chưa có việc", "mute"];
        if (td >= 100) return ["Hoàn thành", "ok"];
        if (kt && kt < homNay()) return ["Đã trễ", "bad"];
        if (td > 0) return ["Đang làm", ""];
        return ["Chưa thực hiện", "mute"];
    }
    function chipTD(td, kt) {
        if (td == null) return "<span class='dax-chip'>—</span>";
        var t = trangThaiTD(td, kt)[1]; return "<span class='dax-chip' data-t='" + (t === "ok" ? "ok" : t === "bad" ? "bad" : td >= 50 ? "info" : "warn") + "'>" + pt(td, 0) + "</span>";
    }
    /* phân bổ chi phí kế hoạch theo tháng: hạng mục có ngày → chia theo số ngày từng tháng; không ngày → chia đều các tháng dự án */
    function dongTien(hm, o) {
        var bd0 = ngayD(o.batDau), kt0 = ngayD(o.ketThuc), thang = {}, khoa = [];
        function cong(d, v) { var k = d.getFullYear() * 100 + d.getMonth(); if (!(k in thang)) { thang[k] = 0; khoa.push(k); } thang[k] += v; }
        hm.forEach(function (h) {
            if (!h.kh) return; var a = h.bd || bd0, b = h.kt || kt0;
            if (!a || !b || b < a) { cong(a || b || homNay(), h.kh); return; }
            var tong = soNgay(a, b) + 1, d = new Date(a);
            while (d <= b) { var cuoi = new Date(d.getFullYear(), d.getMonth() + 1, 0), den = cuoi < b ? cuoi : b, n = soNgay(d, den) + 1; cong(d, h.kh * n / tong); d = new Date(d.getFullYear(), d.getMonth() + 1, 1); }
        });
        khoa.sort(function (a, b) { return a - b; });
        return khoa.map(function (k) { return { k: k, t: "T" + (k % 100 + 1) + "/" + Math.floor(k / 100), kh: thang[k] }; });
    }

    /* ---------------- Gantt theo tuần ---------------- */
    function khungGantt(ds, o) {
        var bd = null, kt = null, tt = function (a, b) { if (a && (!bd || a < bd)) bd = a; if (b && (!kt || b > kt)) kt = b; };
        ds.forEach(function (x) { tt(x.bd, x.kt); }); tt(ngayD(o.batDau), ngayD(o.ketThuc));
        if (!bd || !kt) return null;
        var a = dauTuan(bd), b = dauTuan(kt); b.setDate(b.getDate() + 7);
        var tuan = []; for (var d = new Date(a); d < b; d.setDate(d.getDate() + 7)) tuan.push(new Date(d));
        if (tuan.length > 78) { tuan = tuan.filter(function (x, i) { return i % 2 === 0; }); }
        var tong = soNgay(a, b), thang = [];
        tuan.forEach(function (w) { var k = w.getMonth() + "/" + w.getFullYear(), c = thang[thang.length - 1]; if (c && c.k === k) c.n++; else thang.push({ k: k, t: "Tháng " + (w.getMonth() + 1) + "/" + w.getFullYear(), n: 1 }); });
        return {
            a: a, b: b, tong: tong,
            x: function (d) { return Math.max(0, Math.min(100, soNgay(a, d) / tong * 100)); },
            dau: "<div class='dax-gtd dax-thang'>" + thang.map(function (m) { return "<span style='flex-grow:" + m.n + "'>" + E(m.t) + "</span>"; }).join("") + "</div><div class='dax-gtd'>" + tuan.map(function (w) { return "<span>W" + tuanSo(w) + "</span>"; }).join("") + "</div>"
        };
    }
    function thanhGantt(g, bd, kt, td, nhan) {
        var vach = "";
        var n = homNay(); if (n >= g.a && n <= g.b) vach += "<i class='dax-vach dax-nay' style='left:" + g.x(n).toFixed(2) + "%' title='Hôm nay " + dm(n) + "'></i>";
        if (g.han) vach += "<i class='dax-vach' style='left:" + g.x(g.han).toFixed(2) + "%' title='Hạn dự án " + dm(g.han) + "'></i>";
        if (!bd || !kt) return "<div class='dax-gantt'>" + vach + "</div>";
        var l = g.x(bd), r = g.x(new Date(kt.getFullYear(), kt.getMonth(), kt.getDate() + 1)), t = trangThaiTD(td, kt)[1];
        return "<div class='dax-gantt'>" + vach + "<span class='dax-thanh' data-t='" + t + "' style='left:" + l.toFixed(2) + "%;width:" + Math.max(0.6, r - l).toFixed(2) + "%' title='" + E((nhan || "") + " · " + dm(bd) + " – " + dm(kt) + (td != null ? " · " + pt(td, 0) : "")) + "'>" +
            (td ? "<u style='width:" + Math.min(100, td).toFixed(0) + "%'></u>" : "") + E(nhan || "") + "</span></div>";
    }

    /* ================= TAB KẾ HOẠCH ================= */
    function tabKeHoach($el, o, bo) {
        var che = "timeline", mo = {}, du = null;
        $el.html(DANG("Đang đọc kế hoạch chi phí và công việc…"));
        $.when(bo.kh(), bo.cv().then(null, function () { return $.Deferred().resolve([]); })).done(function (kh, cv) { du = { kh: kh, cv: cv, hm: hangMuc(kh, cv) }; ve(); })
            .fail(function (t) { $el.html(TRONG(t, "exclamation-circle")); });
        function ve() {
            var kh = du.kh && du.kh.KeHoach, hm = du.hm, tong = hm.reduce(function (a, h) { return a + h.kh; }, 0);
            var dau = "<div class='dax-dau'><h3><i class='fas fa-calendar-alt' aria-hidden='true'></i>Kế hoạch triển khai &amp; dự toán chi phí" +
                (kh ? "<small>Phiên bản " + E(kh.PhienBan) + " · " + E(kh.TrangThaiText || (kh.TrangThai === 2 ? "Đã duyệt" : "Chưa duyệt")) + "</small>" : "") + "</h3>" +
                "<div class='dax-nut'><a class='btn btn-light border' href='/KeHoachChiPhi/Index' target='_blank' rel='noopener'><i class='fas fa-" + (kh ? "edit" : "plus") + " mr-1' aria-hidden='true'></i>" + (kh ? "Chỉnh sửa kế hoạch" : "Lập kế hoạch") + "</a>" +
                "<div class='dax-gat' role='group' aria-label='Cách xem'>" + [["timeline", "stream", "Timeline"], ["ds", "list", "Danh sách"], ["thang", "calendar", "Theo tháng"]].map(function (x) { return "<button type='button' data-dax-che='" + x[0] + "' aria-pressed='" + (che === x[0]) + "'><i class='fas fa-" + x[1] + " mr-1' aria-hidden='true'></i>" + x[2] + "</button>"; }).join("") + "</div>" +
                "<button type='button' class='btn btn-light border' data-dax-phong title='Phóng to / thu nhỏ' aria-label='Phóng to'><i class='fas fa-expand' aria-hidden='true'></i></button></div></div>";
            var than;
            if (!hm.length) than = TRONG(du.kh && du.kh.KeHoach === null ? "Dự án chưa có kế hoạch chi phí và chưa có công việc. Bấm «Lập kế hoạch» để bắt đầu." : "Kế hoạch chưa có hạng mục.", "calendar-plus");
            else if (che === "thang") than = bangThang(hm, tong);
            else than = bangHangMuc(hm, tong, che === "timeline");
            var tien = dongTien(hm, o), luy = 0;
            var moc = hm.filter(function (h) { return h.kt; }).sort(function (a, b) { return a.kt - b.kt; });
            $el.html("<section class='dax-hop' data-dax-khung>" + dau + than + "</section>" +
                (hm.length ? "<div class='dax-luoi3'>" +
                    "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i>Cơ cấu chi phí kế hoạch</h3></div><div class='dax-than'>" +
                    (tong ? bangTron(hm.filter(function (h) { return h.kh; }).map(function (h) { return { t: h.ten, v: h.kh }; }), tong, trd(tong, 2), "triệu đồng", "Tổng chi phí kế hoạch") : TRONG("Chưa có số tiền kế hoạch")) + "</div></section>" +
                    "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-chart-bar' aria-hidden='true'></i>Dòng tiền kế hoạch<small>(triệu đồng)</small></h3></div><div class='dax-than'>" +
                    (tien.length ? cot(tien.slice(-8)) + "<div class='dax-tongket'><i class='fas fa-coins' aria-hidden='true'></i>Tổng dự kiến: " + trd(tong) + " triệu đồng</div>" : TRONG("Chưa có ngày để chia dòng tiền")) + "</div></section>" +
                    "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-flag' aria-hidden='true'></i>Các mốc kế hoạch quan trọng</h3></div><div class='dax-than'>" +
                    (moc.length ? "<ul class='dax-moc'>" + moc.slice(0, 8).map(function (h) { var xong = h.tienDo != null && h.tienDo >= 100; return "<li><i class='" + (xong ? "fas fa-check-circle is-tot" : "far fa-circle") + "' aria-hidden='true'></i><span>" + (xong ? "Hoàn tất " : "Hoàn thành ") + E(h.ten.charAt(0).toLowerCase() + h.ten.slice(1)) + "</span><b>" + dd(h.kt) + "</b></li>"; }).join("") +
                        (o.ketThuc ? "<li><i class='far fa-flag' aria-hidden='true'></i><span>Hạn hoàn thành dự án</span><b>" + dd(o.ketThuc) + "</b></li>" : "") + "</ul>" : TRONG("Các hạng mục chưa có ngày kết thúc")) + "</div></section></div>" : ""));
        }
        function bangHangMuc(hm, tong, gantt) {
            var g = gantt ? khungGantt(hm, o) : null; if (g) g.han = ngayD(o.ketThuc);
            var stt = 0, h = "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th class='giua'>#</th><th>Hạng mục / Công việc</th><th>Phụ trách</th><th class='giua'>Bắt đầu</th><th class='giua'>Kết thúc</th><th class='so'>Chi phí KH<br><small>(triệu đồng)</small></th><th class='giua'>Tiến độ</th>" + (g ? "<th class='dax-gcot'>" + g.dau + "</th>" : "") + "</tr></thead><tbody>";
            hm.forEach(function (x, i) {
                stt++; var k = "h" + i, md = mo[k] !== false, con = x.dong.length > 1 || (x.dong.length === 1 && x.dong[0].NoiDungChi !== x.ten);
                h += "<tr class='dax-nhom'" + (con ? " data-dax-mo='" + k + "'" : "") + "><td class='giua'>" + stt + "</td><td class='dax-ten'>" + (con ? "<button type='button' class='dax-mo' aria-expanded='" + md + "' aria-label='Mở hạng mục'><i class='fas fa-chevron-" + (md ? "down" : "right") + "' aria-hidden='true'></i></button>" : "<span class='dax-mo'></span>") + E(x.ten) +
                    (x.viec.length ? " <small class='text-muted font-weight-normal'>(" + x.viec.length + " việc)</small>" : "") + "</td><td>" + (x.phuTrach ? "<span class='dax-nguoi'><i class='fas fa-user' aria-hidden='true'></i>" + E(x.phuTrach) + "</span>" : "<span class='text-muted'>—</span>") +
                    "</td><td class='giua'>" + dm(x.bd) + "</td><td class='giua'>" + dm(x.kt) + "</td><td class='so'>" + (x.kh ? trd(x.kh, 1) : "—") + "</td><td class='giua'>" + chipTD(x.tienDo, x.kt) + "</td>" + (g ? "<td class='dax-gcot'>" + thanhGantt(g, x.bd, x.kt, x.tienDo, x.ten + (x.kh ? " (" + trd(x.kh, 1) + ")" : "")) + "</td>" : "") + "</tr>";
                if (con && md) x.dong.forEach(function (d) {
                    h += "<tr class='dax-con'><td></td><td class='dax-ten'><i class='fas fa-caret-right text-muted mr-2' aria-hidden='true'></i>" + E(d.NoiDungChi) + (d.DVT ? " <small class='text-muted'>· " + E([d.SoLuong != null ? n0(d.SoLuong) : "", d.DVT].join(" ").trim()) + (d.DonGia ? " × " + n0(d.DonGia) : "") + "</small>" : "") +
                        "</td><td></td><td></td><td></td><td class='so'>" + trd(d.ThanhTien, 1) + "</td><td></td>" + (g ? "<td class='dax-gcot'>" + thanhGantt(g, null, null) + "</td>" : "") + "</tr>";
                });
            });
            var tdc = (function () { var w = 0, s = 0; hm.forEach(function (x) { if (x.tienDo != null) { w += x.kh || 1; s += (x.kh || 1) * x.tienDo; } }); return w ? s / w : null; })();
            h += "<tr class='dax-tong'><td></td><td>Σ Tổng chi phí kế hoạch</td><td></td><td></td><td></td><td class='so'>" + trd(tong, 1) + "</td><td class='giua'>" + chipTD(tdc) + "</td>" + (g ? "<td></td>" : "") + "</tr></tbody></table></div>";
            if (g) h += "<div class='dax-chu'><span><i class='dax-o' style='background:var(--color-success,#2e9d5b)'></i>Hoàn thành</span><span><i class='dax-o' style='background:var(--primary-color)'></i>Đang làm</span><span><i class='dax-o' style='background:var(--color-danger,#d9534f)'></i>Đã trễ</span><span><i class='dax-o' style='background:#8e7cc3'></i>Chưa thực hiện</span><span class='dax-day'><span>Đường xanh: hôm nay</span><span>Đường đỏ: hạn dự án</span></span></div>";
            return h;
        }
        function bangThang(hm, tong) {
            var th = {}, cot = [];
            hm.forEach(function (x) { dongTien([x], o).forEach(function (m) { if (!(m.k in th)) { th[m.k] = m.t; cot.push(m.k); } x["m" + m.k] = m.kh; }); });
            cot.sort(function (a, b) { return a - b; });
            if (!cot.length) return TRONG("Chưa có ngày để chia theo tháng");
            return "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th>Hạng mục</th>" + cot.map(function (k) { return "<th class='so'>" + th[k] + "</th>"; }).join("") + "<th class='so'>Cộng</th></tr></thead><tbody>" +
                hm.map(function (x) { return "<tr><td class='dax-ten'>" + E(x.ten) + "</td>" + cot.map(function (k) { return "<td class='so'>" + (x["m" + k] ? trd(x["m" + k], 1) : "") + "</td>"; }).join("") + "<td class='so'><b>" + trd(x.kh, 1) + "</b></td></tr>"; }).join("") +
                "<tr class='dax-tong'><td>Cộng (triệu đồng)</td>" + cot.map(function (k) { return "<td class='so'>" + trd(hm.reduce(function (a, x) { return a + N(x["m" + k]); }, 0), 1) + "</td>"; }).join("") + "<td class='so'>" + trd(tong, 1) + "</td></tr></tbody></table></div>";
        }
        $el.off(".daxkh").on("click.daxkh", "[data-dax-che]", function () { che = this.getAttribute("data-dax-che"); ve(); })
            .on("click.daxkh", "tr[data-dax-mo]", function () { var k = this.getAttribute("data-dax-mo"); mo[k] = mo[k] === false; ve(); })
            .on("click.daxkh", "[data-dax-phong]", function () { phongTo($(this).closest("[data-dax-khung]")); });
    }
    function phongTo($k) {
        var bat = !$k.hasClass("dax-phongto"); $k.toggleClass("dax-phongto", bat);
        $k.find("[data-dax-phong] i").attr("class", "fas fa-" + (bat ? "compress" : "expand"));
        $(document).off("keydown.daxphong"); if (bat) $(document).on("keydown.daxphong", function (e) { if (e.key === "Escape") { e.stopPropagation(); phongTo($k); } });
    }

    /* ================= TAB CÔNG VIỆC ================= */
    function tabCongViec($el, o, bo) {
        var ds = [], st = { pham: "all", loc: "", tim: "", tt: "", ut: "", gd: "", che: "timeline", mo: {} };
        $el.html(DANG("Đang đọc công việc của dự án…"));
        // dữ liệu đã nhớ thì .done chạy ngay — chờ hết khai báo (var TT…) bên dưới rồi mới vẽ
        setTimeout(function () { bo.cv().done(function (r) { ds = r || []; ve(); }).fail(function (t) { $el.html(TRONG(t, "exclamation-circle")); }); }, 0);
        function trangThai(v) {
            if (v.TrangThaiId === 6 || N(v.TienDo) >= 100) return "xong";
            var kt = ngayD(v.DuKienDenNgay); if (kt && kt < homNay()) return "tre";
            if (v.SanSangDuyetHT || v.SanSangXacNhan) return "cho";
            return N(v.TienDo) > 0 || v.TrangThaiId === 2 || v.TrangThaiId === 3 ? "lam" : "chua";
        }
        var TT = { chua: ["Chưa thực hiện", "mute"], lam: ["Đang làm", ""], cho: ["Chờ duyệt", "warn"], tre: ["Đã trễ", "bad"], xong: ["Hoàn thành", "ok"] };
        function utien(v) { var p = N(v.Priority); return p >= 3 ? ["Cao", "bad"] : p === 2 ? ["TB", "warn"] : ["Thấp", ""]; }
        function cuaToi(v) { var u = String(o.user || "").toLowerCase(); return !!u && [v.NguoiThucHienUser, v.UserName].some(function (x) { return String(x || "").toLowerCase() === u; }); }
        function loc() {
            var t = chuan(st.tim), n7 = new Date(homNay().getTime() + 7 * 864e5);
            return ds.filter(function (v) {
                var s = trangThai(v), kt = ngayD(v.DuKienDenNgay);
                if (st.pham === "toi" && !cuaToi(v)) return false;
                if (st.loc === "lam" && s !== "lam" && s !== "cho") return false;
                if (st.loc === "tre" && s !== "tre") return false;
                if (st.loc === "xong" && s !== "xong") return false;
                if (st.loc === "han7" && !(s !== "xong" && kt && kt >= homNay() && kt <= n7)) return false;
                if (st.loc === "gan" && !(s !== "xong" && N(v.TienDo) >= 80)) return false;
                if (st.tt && s !== st.tt) return false;
                if (st.ut && utien(v)[0] !== st.ut) return false;
                if (st.gd && (v.CongViecGiaiDoan || v.GiaiDoan || "Khác") !== st.gd) return false;
                return !t || chuan([v.TenCongViec, v.NguoiThucHien, v.CongViecGiaiDoan].join(" ")).indexOf(t) >= 0;
            });
        }
        function ve() {
            var dem = { tong: ds.length, lam: 0, tre: 0, xong: 0 }, gkh = 0, gtt = 0, toi = ds.filter(cuaToi).length;
            ds.forEach(function (v) { var s = trangThai(v); if (s === "lam" || s === "cho") dem.lam++; if (s === "tre") dem.tre++; if (s === "xong") dem.xong++; gkh += N(v.GioCongDuKien); gtt += N(v.SoGioThucTe || v.TongThoiGianThucHien); });
            var n7 = new Date(homNay().getTime() + 7 * 864e5), han7 = ds.filter(function (v) { var kt = ngayD(v.DuKienDenNgay); return trangThai(v) !== "xong" && kt && kt >= homNay() && kt <= n7; }).length,
                gan = ds.filter(function (v) { return trangThai(v) !== "xong" && N(v.TienDo) >= 80; }).length;
            var gds = []; ds.forEach(function (v) { var g = v.CongViecGiaiDoan || v.GiaiDoan || "Khác"; if (gds.indexOf(g) < 0) gds.push(g); });
            var l = loc(), tyle = gkh ? gtt * 100 / gkh : 0;
            var nutDem = function (k, b, chu, icon, lop) { return "<button type='button' data-dax-loc='" + k + "' aria-pressed='" + (st.loc === k) + "' class='" + (lop || "") + "'><i class='fas fa-" + icon + "' aria-hidden='true'></i><span><b>" + b + "</b><small>" + chu + "</small></span></button>"; };
            var h = "<div class='dax-luoi2'><section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-clipboard-list' aria-hidden='true'></i>Tổng quan công việc</h3></div><div class='dax-than'><div class='dax-dem'>" +
                nutDem("", dem.tong, "Tổng công việc", "layer-group") + nutDem("lam", dem.lam, "Đang làm", "play-circle") + nutDem("tre", dem.tre, "Đã trễ", "exclamation-triangle", dem.tre ? "is-xau" : "") + nutDem("xong", dem.xong, "Hoàn thành", "check-circle", "is-tot") + "</div></div></section>" +
                "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-clock' aria-hidden='true'></i>So sánh giờ công</h3></div><div class='dax-than'><div class='dax-tron' style='justify-content:space-around'>" +
                "<div class='text-center'><b style='font-size:22px'>" + n0(gkh) + " giờ</b><small class='d-block text-muted'>Kế hoạch</small></div>" +
                "<div class='text-center'><b style='font-size:22px'>" + n0(gtt) + " giờ</b><small class='d-block text-muted'>Thực tế đã ghi</small></div>" +
                "<div class='dax-vong' style='--p:" + Math.min(100, tyle).toFixed(0) + ";--vm:" + (tyle > 100 ? "var(--color-danger,#d9534f)" : "var(--primary-color)") + "' title='Giờ thực tế / kế hoạch'><span>" + pt(tyle, 0) + "</span></div></div></div></section></div>";
            h += "<section class='dax-hop' data-dax-khung><div class='dax-pham'><span>Phạm vi xem:</span><div class='dax-gat' role='group' aria-label='Phạm vi xem'>" +
                "<button type='button' data-dax-pham='toi' aria-pressed='" + (st.pham === "toi") + "'" + (o.user ? "" : " disabled title='Không xác định được tài khoản'") + "><i class='fas fa-user mr-1' aria-hidden='true'></i>Việc của tôi (" + toi + ")</button>" +
                "<button type='button' data-dax-pham='all' aria-pressed='" + (st.pham === "all") + "'><i class='fas fa-users mr-1' aria-hidden='true'></i>Toàn bộ dự án (" + ds.length + ")</button></div>" +
                (st.pham === "toi" ? "<span><i class='fas fa-info-circle mr-1' aria-hidden='true'></i>Chỉ hiển thị công việc bạn thực hiện</span>" : "") + "</div>" +
                "<div class='dax-loc'><input type='search' data-dax-tim placeholder='Tìm công việc, người phụ trách…' aria-label='Tìm công việc' value='" + E(st.tim) + "'>" +
                "<select data-dax-sel='tt' aria-label='Trạng thái'><option value=''>Trạng thái: Tất cả</option>" + Object.keys(TT).map(function (k) { return "<option value='" + k + "'" + (st.tt === k ? " selected" : "") + ">" + TT[k][0] + "</option>"; }).join("") + "</select>" +
                "<select data-dax-sel='ut' aria-label='Ưu tiên'><option value=''>Ưu tiên: Tất cả</option>" + ["Cao", "TB", "Thấp"].map(function (k) { return "<option" + (st.ut === k ? " selected" : "") + ">" + k + "</option>"; }).join("") + "</select>" +
                "<select data-dax-sel='gd' aria-label='Giai đoạn'><option value=''>Giai đoạn: Tất cả</option>" + gds.map(function (k) { return "<option" + (st.gd === k ? " selected" : "") + ">" + E(k) + "</option>"; }).join("") + "</select>" +
                "<div class='dax-gat' role='group' aria-label='Cách xem'>" + [["ds", "list", "Danh sách"], ["timeline", "stream", "Timeline"], ["kanban", "columns", "Kanban"]].map(function (x) { return "<button type='button' data-dax-che='" + x[0] + "' aria-pressed='" + (st.che === x[0]) + "'><i class='fas fa-" + x[1] + " mr-1' aria-hidden='true'></i>" + x[2] + "</button>"; }).join("") + "</div>" +
                "<a class='btn btn-primary' href='/QuanLyCongViec' target='_blank' rel='noopener'><i class='fas fa-plus mr-1' aria-hidden='true'></i>Đăng ký công việc</a>" +
                "<button type='button' class='btn btn-light border' data-dax-phong title='Phóng to / thu nhỏ' aria-label='Phóng to'><i class='fas fa-expand' aria-hidden='true'></i></button></div>" +
                (st.che === "kanban" ? kanban(l) : bangViec(l, st.che === "timeline")) +
                "<div class='dax-chu'><span><i class='dax-o' style='background:var(--color-success,#2e9d5b)'></i>Hoàn thành</span><span><i class='dax-o' style='background:var(--primary-color)'></i>Đang làm</span><span><i class='dax-o' style='background:var(--color-danger,#d9534f)'></i>Đã trễ</span><span><i class='dax-o' style='background:#8e7cc3'></i>Chưa thực hiện</span>" +
                "<span class='dax-day'><span>Giờ kế hoạch: <b>" + n0(l.reduce(function (a, v) { return a + N(v.GioCongDuKien); }, 0)) + " giờ</b></span><span>Giờ thực tế: <b>" + n0(l.reduce(function (a, v) { return a + N(v.SoGioThucTe || v.TongThoiGianThucHien); }, 0)) + " giờ</b></span><span>Hiển thị: <b>" + l.length + "/" + ds.length + "</b></span></span></div></section>";
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-bell' aria-hidden='true'></i>Công việc sắp tới / Cần chú ý</h3></div><div class='dax-canh'>" +
                "<button type='button' class='is-xau' data-dax-loc='tre'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i><b>" + dem.tre + "</b> công việc đã trễ hạn cần xử lý</button>" +
                "<button type='button' class='is-vua' data-dax-loc='han7'><i class='fas fa-calendar-day' aria-hidden='true'></i><b>" + han7 + "</b> công việc đến hạn trong 7 ngày</button>" +
                "<button type='button' class='is-tot' data-dax-loc='gan'><i class='fas fa-sync-alt' aria-hidden='true'></i><b>" + gan + "</b> công việc đang làm (≥ 80%)</button></div></section>";
            var dangTim = $el.find("[data-dax-tim]").is(":focus");
            $el.html(h);
            if (dangTim) { var i = $el.find("[data-dax-tim]")[0]; i.focus(); i.setSelectionRange(i.value.length, i.value.length); }
        }
        function bangViec(l, gantt) {
            if (!l.length) return TRONG(ds.length ? "Không có công việc phù hợp bộ lọc" : "Dự án chưa có công việc");
            var nhom = [], m = {};
            l.forEach(function (v) { var g = v.CongViecGiaiDoan || v.GiaiDoan || "Khác"; if (!m[g]) { m[g] = { t: g, v: [] }; nhom.push(m[g]); } m[g].v.push(v); });
            var bd = [], g = gantt ? khungGantt(l.map(function (v) { return { bd: ngayD(v.DuKienTuNgay || v.NgayBatDau), kt: ngayD(v.DuKienDenNgay) }; }), o) : null; if (g) g.han = ngayD(o.ketThuc);
            var h = "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th class='giua'>#</th><th>Công việc / Hạng mục</th><th class='giua'>Ưu tiên</th><th>Phụ trách</th><th class='giua'>Bắt đầu</th><th class='giua'>Kết thúc</th><th class='so'>KH (giờ)</th><th class='so'>TT (giờ)</th><th class='giua'>Tiến độ</th>" + (g ? "<th class='dax-gcot'>" + g.dau + "</th>" : "") + "</tr></thead><tbody>";
            nhom.forEach(function (n, i) {
                var k = "g" + i, md = st.mo[k] !== false, gkh = 0, gtt = 0, a = null, b = null, w = 0, s = 0;
                n.v.forEach(function (v) { gkh += N(v.GioCongDuKien); gtt += N(v.SoGioThucTe || v.TongThoiGianThucHien); var x = ngayD(v.DuKienTuNgay || v.NgayBatDau), y = ngayD(v.DuKienDenNgay); if (x && (!a || x < a)) a = x; if (y && (!b || y > b)) b = y; var ww = Math.max(N(v.GioCongDuKien), 1); w += ww; s += ww * (trangThai(v) === "xong" ? 100 : N(v.TienDo)); });
                var td = w ? s / w : 0;
                h += "<tr class='dax-nhom' data-dax-mo='" + k + "'><td class='giua'>" + (i + 1) + "</td><td class='dax-ten'><button type='button' class='dax-mo' aria-expanded='" + md + "' aria-label='Mở nhóm'><i class='fas fa-chevron-" + (md ? "down" : "right") + "' aria-hidden='true'></i></button>" + E(n.t) + " (" + n.v.length + ")</td><td></td><td></td><td class='giua'>" + dm(a) + "</td><td class='giua'>" + dm(b) + "</td><td class='so'>" + n0(gkh) + "</td><td class='so'>" + n0(gtt) + "</td><td class='giua'>" + chipTD(td, b) + "</td>" + (g ? "<td class='dax-gcot'>" + thanhGantt(g, a, b, td, "") + "</td>" : "") + "</tr>";
                if (md) n.v.forEach(function (v, j) {
                    var s2 = trangThai(v), u = utien(v), x = ngayD(v.DuKienTuNgay || v.NgayBatDau), y = ngayD(v.DuKienDenNgay), tdv = s2 === "xong" ? 100 : N(v.TienDo), mk = "v" + v.Id;
                    h += "<tr class='dax-con' data-dax-mo='" + mk + "'><td class='giua text-muted'>" + (i + 1) + "." + (j + 1) + "</td><td class='dax-ten'>" + E(v.TenCongViec) + (v.CountFiles ? " <small class='text-muted'><i class='fas fa-paperclip' aria-hidden='true'></i> " + v.CountFiles + "</small>" : "") +
                        "</td><td class='giua'><span class='dax-chip' data-t='" + u[1] + "'>" + u[0] + "</span></td><td>" + (v.NguoiThucHien ? "<span class='dax-nguoi'>" + (v.Avatar || v.AnhDaiDienNguoiThucHien ? "<img class='dax-anh' alt='' src='" + E(v.Avatar || v.AnhDaiDienNguoiThucHien) + "' onerror='this.remove()'>" : "<i class='fas fa-user-circle' aria-hidden='true'></i>") + E(v.NguoiThucHien) + "</span>" : "<span class='text-muted'>Chưa giao</span>") +
                        "</td><td class='giua'>" + dm(x) + "</td><td class='giua'>" + dm(y) + "</td><td class='so'>" + n0(v.GioCongDuKien) + "</td><td class='so'>" + n0(v.SoGioThucTe || v.TongThoiGianThucHien) + "</td><td class='giua'><span class='dax-chip' data-t='" + (TT[s2][1] || "info") + "'>" + pt(tdv, 0) + "</span></td>" +
                        (g ? "<td class='dax-gcot'>" + thanhGantt(g, x, y, tdv, "") + "</td>" : "") + "</tr>";
                    if (st.mo[mk] === true) h += "<tr class='dax-chitiet'><td></td><td colspan='" + (g ? 9 : 8) + "'><b>" + TT[s2][0] + "</b>" + (v.TrangThai ? " · " + E(v.TrangThai) : "") + (v.NguoiKiemTra ? " · Kiểm tra: " + E(v.NguoiKiemTra) : "") + (v.AssignName ? " · Giao bởi: " + E(v.AssignName) : "") +
                        (v.ThucTeDenNgay ? " · Hoàn thành thực tế: " + dd(v.ThucTeDenNgay) : "") + (v.GhiChu ? "<div class='mt-1'>" + E(String(v.GhiChu).replace(/<[^>]*>/g, " ")).slice(0, 400) + "</div>" : "") +
                        " · <a href='/QuanLyCongViec' target='_blank' rel='noopener'>Mở ở Quản lý công việc</a></td></tr>";
                });
            });
            return h + "</tbody></table></div>";
        }
        function kanban(l) {
            if (!l.length) return TRONG("Không có công việc phù hợp bộ lọc");
            return "<div class='dax-kanban'>" + ["chua", "lam", "cho", "tre", "xong"].map(function (k) {
                var c = l.filter(function (v) { return trangThai(v) === k; });
                return "<section><h4>" + TT[k][0] + " (" + c.length + ")</h4>" + c.slice(0, 60).map(function (v) { return "<article><b>" + E(v.TenCongViec) + "</b>" + E(v.NguoiThucHien || "Chưa giao") + " · " + dm(v.DuKienDenNgay) + " · " + pt(trangThai(v) === "xong" ? 100 : N(v.TienDo), 0) + "</article>"; }).join("") + (c.length > 60 ? "<small>… và " + (c.length - 60) + " việc</small>" : "") + "</section>";
            }).join("") + "</div>";
        }
        var hen = null;
        $el.off(".daxcv").on("click.daxcv", "[data-dax-loc]", function () { var k = this.getAttribute("data-dax-loc"); st.loc = st.loc === k ? "" : k; ve(); })
            .on("click.daxcv", "[data-dax-pham]", function () { st.pham = this.getAttribute("data-dax-pham"); ve(); })
            .on("click.daxcv", "[data-dax-che]", function () { st.che = this.getAttribute("data-dax-che"); ve(); })
            .on("change.daxcv", "[data-dax-sel]", function () { st[this.getAttribute("data-dax-sel")] = this.value; ve(); })
            .on("input.daxcv", "[data-dax-tim]", function () { st.tim = this.value; clearTimeout(hen); hen = setTimeout(ve, 250); })
            .on("click.daxcv", "tr[data-dax-mo]", function (e) { if ($(e.target).closest("a").length) return; var k = this.getAttribute("data-dax-mo"); st.mo[k] = k.charAt(0) === "v" ? !st.mo[k] : st.mo[k] === false; ve(); })
            .on("click.daxcv", "[data-dax-phong]", function () { phongTo($(this).closest("[data-dax-khung]")); });
    }

    /* ================= TAB CHI PHÍ ================= */
    function tabChiPhi($el, o, bo) {
        var du = null, st = { tim: "", nhom: "", tt: "", tu: "", den: "", mo: {} };
        setTimeout(tai, 0);
        function tai() {
            $el.html(DANG("Đang tổng hợp chi phí kế hoạch – thực tế…"));
            $.when(bo.kh(), bo.tq().then(null, function () { return $.Deferred().resolve(null); }), bo.nguon().then(null, function () { return $.Deferred().resolve(null); }))
                .done(function (kh, tq, ng) { du = tinh(kh, tq, ng); ve(); o.capNhatDem && o.capNhatDem(); })
                .fail(function (t) { $el.html(TRONG(t, "exclamation-circle")); });
        }
        function tinh(kh, tq, ng) {
            var ct = (kh && kh.KeHoach && kh.KeHoach.ChiTiet) || [], kc = (kh && kh.KhoanChi) || [], nhom = [], m = {};
            function lay(id, ten, sx) { var k = id ? String(id).toLowerCase() : "ps"; if (!m[k]) { m[k] = { id: id, ten: ten || "Khác", sx: sx == null ? 999 : sx, dong: [], kh: 0, tt: 0, cho: 0 }; nhom.push(m[k]); } return m[k]; }
            var dongMap = {};
            ct.forEach(function (x) { var n = lay(x.NhomViecId, x.TenNhomViec, x.NhomViecSort), d = { x: x, kc: [], tt: 0, cho: 0, sl: 0 }; n.dong.push(d); n.kh += N(x.ThanhTien); dongMap[String(x.Id).toLowerCase()] = { n: n, d: d }; });
            var ps = null;
            kc.forEach(function (k) {
                var ref = k.DongKeHoachId && dongMap[String(k.DongKeHoachId).toLowerCase()], d, n;
                if (ref) { d = ref.d; n = ref.n; }
                else { ps = ps || lay(null, "Phát sinh ngoài kế hoạch", 1000); n = ps; d = { x: { Id: k.Id, NoiDungChi: k.NoiDungChi, DVT: k.DVT, TenNhomViec: k.TenNhomViec }, kc: [], tt: 0, cho: 0, sl: 0, ps: true }; n.dong.push(d); }
                d.kc.push(k);
                if (k.TrangThaiId === 0) { d.cho += N(k.ThanhTienThucTe); n.cho += N(k.ThanhTienThucTe); }
                else { d.tt += N(k.ThanhTienThucTe); d.sl += N(k.SoLuong) * (N(k.ThoiGian) || 1); n.tt += N(k.ThanhTienThucTe); }
            });
            nhom.sort(function (a, b) { return a.sx - b.sx; });
            var tongKH = nhom.reduce(function (a, n) { return a + n.kh; }, 0), tongKC = nhom.reduce(function (a, n) { return a + n.tt; }, 0);
            var tongTT = tq ? N(tq.TongThucTe) : tongKC, khac = Math.max(0, tongTT - tongKC);
            return { kh: kh, tq: tq, ng: ng, nhom: nhom, tongKH: tq && N(tq.KeHoach) ? N(tq.KeHoach) : tongKH, tongKHDong: tongKH, tongKC: tongKC, tongTT: tongTT, khac: khac, soKhoan: kc.length, keHoachId: kh && kh.KeHoach && kh.KeHoach.Id };
        }
        function tinhTrang(d) {
            var kh = N(d.x.ThanhTien);
            if (d.ps) return d.cho && !d.tt ? ["Chờ duyệt", "warn", "cho"] : ["Phát sinh", "bad", "ps"];
            if (d.cho && !d.tt) return ["Chờ duyệt", "warn", "cho"];
            if (!d.tt) return ["Chưa chi", "", "chua"];
            if (kh && d.tt > kh) return ["Vượt kế hoạch", "bad", "vuot"];
            if (kh && d.tt >= kh * 0.999) return ["Đã chi đủ", "ok", "da"];
            return ["Đang chi", "info", "da"];
        }
        function vuotDonGia(d) { return !d.ps && d.kc.some(function (k) { return k.TrangThaiId !== 0 && N(k.DonGiaChi) > N(d.x.DonGia) * 1.0001 && N(d.x.DonGia) > 0; }); }
        function ve() {
            var x = du, tyle = x.tongKH ? x.tongTT * 100 / x.tongKH : 0;
            var co = x.nhom.filter(function (n) { return n.tt > 0; }).map(function (n) { return { t: n.ten, v: n.tt }; });
            if (x.khac > 0) co.push({ t: "Lương, thời vụ, phiếu chi khác", v: x.khac });
            var tongCo = co.reduce(function (a, c) { return a + c.v; }, 0);
            // giải ngân lũy kế theo tháng
            var hm = x.nhom.filter(function (n) { return n.kh; }).map(function (n) { return { kh: n.kh, bd: null, kt: null }; });
            var khT = dongTien(hm, o), ttT = ((x.ng && x.ng.Thang) || []).map(function (t) { return { k: t.Nam * 100 + (t.Thang - 1), v: N(t.DaChi) + N(t.Luong) }; }), khoa = {};
            khT.forEach(function (t) { khoa[t.k] = { t: t.t, kh: t.kh, tt: 0 }; }); ttT.forEach(function (t) { (khoa[t.k] = khoa[t.k] || { t: "T" + (t.k % 100 + 1) + "/" + Math.floor(t.k / 100), kh: 0, tt: 0 }).tt += t.v; });
            var ks = Object.keys(khoa).map(Number).sort(function (a, b) { return a - b; }), lk = 0, lt = 0, gn = ks.map(function (k) { lk += khoa[k].kh; lt += khoa[k].tt; return { t: khoa[k].t, kh: lk, tt: lt }; }).slice(-6);
            var h = "<div class='dax-o3'><section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i>Cơ cấu chi phí thực tế</h3></div><div class='dax-than'>" +
                (tongCo ? bangTron(co, tongCo, trd(tongCo, 2), "trđ · " + pt(tyle) + " KH") : TRONG("Chưa phát sinh chi phí")) + "</div></section>" +
                "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-balance-scale' aria-hidden='true'></i>So sánh kế hoạch – thực tế<small>(theo nhóm, trđ)</small></h3></div><div class='dax-cuon'><table class='dax-bang'><thead><tr><th>Nhóm chi phí</th><th class='so'>Kế hoạch</th><th class='so'>Thực tế</th><th class='so'>Chênh lệch</th><th class='so'>Tỷ lệ</th></tr></thead><tbody>" +
                x.nhom.map(function (n) { var cl = n.tt - n.kh; return "<tr><td>" + E(n.ten) + "</td><td class='so'>" + trd(n.kh) + "</td><td class='so'>" + trd(n.tt) + "</td><td class='so' style='color:" + (cl > 0 ? "var(--color-danger,#d9534f)" : "var(--color-success,#2e9d5b)") + "'>" + (cl > 0 ? "+" : "") + trd(cl) + "</td><td class='so'>" + (n.kh ? pt(n.tt * 100 / n.kh) : "—") + "</td></tr>"; }).join("") +
                (x.khac > 0 ? "<tr><td>Lương, thời vụ, phiếu chi khác</td><td class='so'>—</td><td class='so'>" + trd(x.khac) + "</td><td class='so'></td><td class='so'></td></tr>" : "") +
                "<tr class='dax-tong'><td>Tổng cộng</td><td class='so'>" + trd(x.tongKH) + "</td><td class='so'>" + trd(x.tongTT) + "</td><td class='so'>" + ((x.tongTT - x.tongKH) > 0 ? "+" : "") + trd(x.tongTT - x.tongKH) + "</td><td class='so'>" + (x.tongKH ? pt(tyle) : "—") + "</td></tr></tbody></table></div></section>" +
                "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-chart-bar' aria-hidden='true'></i>Tiến độ giải ngân<small>(lũy kế, trđ)</small></h3></div><div class='dax-than'>" +
                (gn.length ? "<div class='dax-chu' style='border:0;padding:0 0 4px'><span><i class='dax-o' style='background:var(--primary-color)'></i>Kế hoạch lũy kế</span><span><i class='dax-o' style='background:var(--color-success,#2e9d5b)'></i>Thực tế lũy kế</span></div>" + cot(gn, true) : TRONG("Chưa có số theo tháng")) + "</div></section></div>";
            // danh sách
            var t = chuan(st.tim), tu = st.tu ? ngayD(st.tu) : null, den = st.den ? ngayD(st.den) : null, stt = 0, coDong = 0;
            var bang = "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th rowspan='2' class='giua'>#</th><th rowspan='2'>Nhóm / Hạng mục chi phí</th><th rowspan='2'>ĐVT</th><th colspan='3' class='giua'>Kế hoạch</th><th colspan='3' class='giua'>Thực tế</th><th colspan='2' class='giua'>Chênh lệch</th><th rowspan='2' class='giua'>Ngày chi</th><th rowspan='2' class='giua'>Chứng từ</th><th rowspan='2' class='giua'>Trạng thái</th><th rowspan='2' class='giua'>Thao tác</th></tr>" +
                "<tr><th class='so'>SL</th><th class='so'>Đơn giá</th><th class='so'>Thành tiền</th><th class='so'>SL</th><th class='so'>Đơn giá</th><th class='so'>Thành tiền</th><th class='so'>Thành tiền</th><th class='so'>Tỷ lệ</th></tr></thead><tbody>";
            x.nhom.forEach(function (n, i) {
                var dong = n.dong.filter(function (d) {
                    var s = tinhTrang(d);
                    if (st.tt && s[2] !== st.tt) return false;
                    if (tu || den) { if (!d.kc.some(function (k) { var nk = ngayD(k.NgayChi); return nk && (!tu || nk >= tu) && (!den || nk <= den); })) return false; }
                    return !t || chuan([d.x.NoiDungChi, n.ten, d.kc.map(function (k) { return k.NoiDungChi + " " + (k.GhiChu || ""); }).join(" ")].join(" ")).indexOf(t) >= 0;
                });
                if (st.nhom && st.nhom !== n.ten) return; if (!dong.length && (t || st.tt || tu || den)) return;
                stt++; coDong++; var k = "n" + i, md = st.mo[k] !== false, cl = n.tt - n.kh;
                bang += "<tr class='dax-nhom' data-dax-mo='" + k + "'><td class='giua'>" + stt + "</td><td class='dax-ten'><button type='button' class='dax-mo' aria-expanded='" + md + "' aria-label='Mở nhóm'><i class='fas fa-chevron-" + (md ? "down" : "right") + "' aria-hidden='true'></i></button>" + E(n.ten) + " (" + n.dong.length + ")</td><td></td><td></td><td></td><td class='so'>" + n0(n.kh) + "</td><td></td><td></td><td class='so'>" + n0(n.tt) + "</td><td class='so' style='color:" + (cl > 0 ? "var(--color-danger,#d9534f)" : "var(--color-success,#2e9d5b)") + "'>" + (cl > 0 ? "+" : "") + n0(cl) + "</td><td class='so'>" + (n.kh ? pt(n.tt * 100 / n.kh) : "—") + "</td><td></td><td></td><td></td><td></td></tr>";
                if (md) dong.forEach(function (d, j) {
                    var s = tinhTrang(d), kh = N(d.x.ThanhTien), cl2 = d.tt - kh, dg = d.sl ? d.tt / d.sl : null, ngc = d.kc.map(function (k2) { return ngayD(k2.NgayChi); }).filter(Boolean).sort(function (a, b) { return b - a; })[0], tep = d.kc.reduce(function (a, k2) { return a + ((k2.ListTepDinhKem && k2.ListTepDinhKem.length) || 0); }, 0), mk = "d" + i + "_" + j;
                    bang += "<tr class='dax-con'><td class='giua text-muted'>" + stt + "." + (j + 1) + "</td><td class='dax-ten'>" + E(d.x.NoiDungChi) + (vuotDonGia(d) ? " <span class='dax-chip' data-t='bad' title='Đơn giá thực tế cao hơn đơn giá kế hoạch'>vượt đơn giá</span>" : "") + "</td><td>" + E(d.x.DVT || "") + "</td>" +
                        "<td class='so'>" + (d.ps ? "" : n0(N(d.x.SoLuong) * (N(d.x.ThoiGian) || 1))) + "</td><td class='so'>" + (d.ps ? "" : n0(d.x.DonGia)) + "</td><td class='so'>" + (d.ps ? "—" : n0(kh)) + "</td>" +
                        "<td class='so'>" + (d.sl ? n0(d.sl) : "0") + "</td><td class='so'>" + (dg ? n0(dg) : "0") + "</td><td class='so'>" + n0(d.tt) + (d.cho ? "<br><small class='text-muted' title='Chờ duyệt'>+" + n0(d.cho) + " chờ</small>" : "") + "</td>" +
                        "<td class='so' style='color:" + (cl2 > 0 ? "var(--color-danger,#d9534f)" : "inherit") + "'>" + (d.ps ? "+" + n0(d.tt) : (cl2 > 0 ? "+" : "") + n0(cl2)) + "</td><td class='so'>" + (kh ? pt(d.tt * 100 / kh) : "—") + "</td>" +
                        "<td class='giua'>" + (ngc ? dd(ngc) : "–") + "</td><td class='giua'>" + (tep ? "<i class='fas fa-paperclip text-muted' aria-hidden='true'></i> " + tep : "–") + "</td><td class='giua'><span class='dax-chip' data-t='" + s[1] + "'>" + s[0] + "</span></td>" +
                        "<td class='giua text-nowrap'>" + (d.kc.length ? "<button type='button' class='btn btn-link p-0' data-dax-xemkc='" + mk + "' title='Xem các khoản chi' aria-label='Xem các khoản chi'><i class='fas fa-eye' aria-hidden='true'></i></button>" : "") +
                        (!d.ps ? " <button type='button' class='btn btn-link p-0 ml-2' data-dax-dk='" + E(d.x.Id) + "' title='Đăng ký chi cho hạng mục này' aria-label='Đăng ký chi'><i class='fas fa-pen' aria-hidden='true'></i></button>" : "") + "</td></tr>";
                    if (st.mo[mk]) bang += d.kc.map(function (k2) { return "<tr class='dax-chitiet'><td></td><td colspan='2'>" + E(k2.NoiDungChi) + (k2.GhiChu ? "<br><small>" + E(k2.GhiChu) + "</small>" : "") + "</td><td colspan='3'></td><td class='so'>" + n0(N(k2.SoLuong) * (N(k2.ThoiGian) || 1)) + "</td><td class='so'>" + n0(k2.DonGiaChi) + "</td><td class='so'>" + n0(k2.ThanhTienThucTe) + "</td><td colspan='2'></td><td class='giua'>" + dd(k2.NgayChi) + "</td><td class='giua'>" + ((k2.ListTepDinhKem || []).map(function (f, fi) { return "<button type='button' class='btn btn-link p-0' data-dax-tep='" + mk + "|" + E(k2.Id) + "|" + fi + "' title='" + E((f.TenFile || "") + (f.TenMoRong || "")) + "'><i class='fas fa-file' aria-hidden='true'></i></button>"; }).join(" ") || "–") + "</td><td class='giua'><span class='dax-chip' data-t='" + (k2.TrangThaiId === 0 ? "warn" : "ok") + "'>" + (k2.TrangThaiId === 0 ? "Chờ duyệt" : "Đã chi") + "</span></td><td></td></tr>"; }).join("");
                });
            });
            if (x.khac > 0 && !st.nhom && !st.tt && !t) bang += "<tr class='dax-nhom'><td class='giua'>" + (++stt) + "</td><td class='dax-ten'><span class='dax-mo'></span>Lương nhân viên, thời vụ, phiếu chi, ĐNTT… <small class='text-muted font-weight-normal'>(xem «Bảng chứng minh» bên dưới)</small></td><td></td><td></td><td></td><td class='so'>—</td><td></td><td></td><td class='so'>" + n0(x.khac) + "</td><td></td><td></td><td></td><td></td><td></td><td class='giua'><button type='button' class='btn btn-link p-0' data-dax-chungminh title='Xem bảng chứng minh' aria-label='Xem bảng chứng minh'><i class='fas fa-eye' aria-hidden='true'></i></button></td></tr>";
            bang += "<tr class='dax-tong'><td></td><td>Σ Tổng cộng (" + x.soKhoan + " khoản ghi nhận)</td><td></td><td></td><td></td><td class='so'>" + n0(x.tongKHDong) + "</td><td></td><td></td><td class='so'>" + n0(x.tongTT) + "</td><td class='so'>" + ((x.tongTT - x.tongKHDong) > 0 ? "+" : "") + n0(x.tongTT - x.tongKHDong) + "</td><td class='so'>" + (x.tongKHDong ? pt(x.tongTT * 100 / x.tongKHDong) : "—") + "</td><td></td><td></td><td></td><td></td></tr></tbody></table></div>";
            if (!coDong && !x.khac) bang = TRONG(x.keHoachId ? "Không có khoản chi phù hợp bộ lọc" : "Dự án chưa có kế hoạch chi phí — lập kế hoạch trước khi đăng ký chi");
            h += "<section class='dax-hop' data-dax-khung><div class='dax-dau'><h3><i class='fas fa-list' aria-hidden='true'></i>Danh sách chi phí<small>(" + x.soKhoan + " khoản)</small></h3><div class='dax-nut'>" +
                "<button type='button' class='btn btn-primary' data-dax-dk=''><i class='fas fa-plus mr-1' aria-hidden='true'></i>Đăng ký chi phí</button>" +
                "<button type='button' class='btn btn-light border' data-dax-tai><i class='fas fa-sync-alt mr-1' aria-hidden='true'></i>Đồng bộ kế hoạch</button>" +
                "<button type='button' class='btn btn-light border' data-dax-phong title='Phóng to / thu nhỏ' aria-label='Phóng to'><i class='fas fa-expand' aria-hidden='true'></i></button></div></div>" +
                "<div class='dax-loc'><input type='search' data-dax-tim placeholder='Tìm hạng mục, nội dung chi…' aria-label='Tìm chi phí' value='" + E(st.tim) + "'>" +
                "<select data-dax-sel='nhom' aria-label='Nhóm chi phí'><option value=''>Nhóm chi phí: Tất cả</option>" + x.nhom.map(function (n) { return "<option" + (st.nhom === n.ten ? " selected" : "") + ">" + E(n.ten) + "</option>"; }).join("") + "</select>" +
                "<select data-dax-sel='tt' aria-label='Trạng thái'><option value=''>Trạng thái: Tất cả</option>" + [["da", "Đã chi"], ["chua", "Chưa chi"], ["cho", "Chờ duyệt"], ["vuot", "Vượt kế hoạch"], ["ps", "Phát sinh"]].map(function (s) { return "<option value='" + s[0] + "'" + (st.tt === s[0] ? " selected" : "") + ">" + s[1] + "</option>"; }).join("") + "</select>" +
                "<input type='date' data-dax-ngay='tu' aria-label='Từ ngày' value='" + E(st.tu) + "'><input type='date' data-dax-ngay='den' aria-label='Đến ngày' value='" + E(st.den) + "'></div>" + bang + "</section>";
            // cảnh báo + đề nghị + giao dịch
            var vuotDG = [], vuotTT = [], psCho = [], cho = 0, soCho = 0;
            x.nhom.forEach(function (n) { n.dong.forEach(function (d) { if (vuotDonGia(d)) vuotDG.push(d); if (!d.ps && N(d.x.ThanhTien) && d.tt > N(d.x.ThanhTien)) vuotTT.push(d); if (d.ps && d.cho) psCho.push(d); d.kc.forEach(function (k2) { if (k2.TrangThaiId === 0) { cho += N(k2.ThanhTienThucTe); soCho++; } }); }); });
            var gd = ((x.ng && x.ng.Khoan) || []).slice().sort(function (a, b) { return String(b.Ngay || "").localeCompare(String(a.Ngay || "")); }).slice(0, 3);
            var soCB = (vuotDG.length ? 1 : 0) + (vuotTT.length ? 1 : 0) + (psCho.length ? 1 : 0);
            h += "<div class='dax-o3'><section class='dax-hop" + (soCB ? " dax-do" : "") + "'><div class='dax-dau'><h3><i class='fas fa-exclamation-triangle' aria-hidden='true' style='color:var(--color-danger,#d9534f)'></i>Cảnh báo chi phí<small>" + (soCB ? "Đang có " + soCB + " vấn đề cần xử lý" : "Không có vấn đề") + "</small></h3></div><ul class='dax-ds'>" +
                (vuotDG.length ? "<li><span>● " + vuotDG.length + " khoản vượt đơn giá kế hoạch (" + E(vuotDG.slice(0, 2).map(function (d) { return d.x.NoiDungChi; }).join(", ")) + ")</span><button type='button' class='btn btn-link p-0' data-dax-xemloc='vuot'>Xem</button></li>" : "") +
                (vuotTT.length ? "<li><span>● " + vuotTT.length + " hạng mục chi vượt thành tiền kế hoạch</span><button type='button' class='btn btn-link p-0' data-dax-xemloc='vuot'>Xem</button></li>" : "") +
                (psCho.length ? "<li><span>● " + psCho.length + " khoản phát sinh ngoài kế hoạch, chờ phê duyệt</span><button type='button' class='btn btn-link p-0' data-dax-xemloc='ps'>Xem</button></li>" : "") +
                (soCB ? "" : "<li><span><i class='fas fa-check-circle mr-1' style='color:var(--color-success,#2e9d5b)' aria-hidden='true'></i>Chi phí đang trong kế hoạch</span></li>") + "</ul></section>" +
                "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-clipboard-check' aria-hidden='true'></i>Đề nghị chờ duyệt</h3></div><div class='dax-than'>" +
                (soCho ? "<p class='mb-2'>Có <b>" + soCho + "</b> khoản chi (" + trd(cho) + " trđ) đang chờ duyệt để cập nhật vào thực tế.</p><button type='button' class='btn btn-light border' data-dax-xemloc='cho'>Xem chi tiết</button> <a class='btn btn-light border ml-1' href='/GhiNhanChiPhiThucTeDuAn/Index' target='_blank' rel='noopener'>Mở màn Ghi nhận chi phí</a>" : "<p class='mb-0 text-muted'>Không có khoản chi nào chờ duyệt.</p>") + "</div></section>" +
                "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-receipt' aria-hidden='true'></i>Giao dịch chi phí gần đây</h3><button type='button' class='btn btn-link p-0' data-dax-chungminh>Xem tất cả <i class='fas fa-arrow-right' aria-hidden='true'></i></button></div><ul class='dax-ds'>" +
                (gd.length ? gd.map(function (g) { return "<li><i class='far fa-file-alt text-muted' aria-hidden='true'></i><span>" + dd(g.Ngay) + " · " + E(g.NoiDung || g.Nguon) + "</span><b>" + n0(g.SoTien) + " đ</b></li>"; }).join("") : "<li><span class='text-muted'>Chưa có giao dịch</span></li>") + "</ul></section></div>";
            var dangTim = $el.find("[data-dax-tim]").is(":focus");
            $el.html(h);
            if (dangTim) { var i2 = $el.find("[data-dax-tim]")[0]; i2.focus(); i2.setSelectionRange(i2.value.length, i2.value.length); }
        }
        var hen = null;
        $el.off(".daxcp").on("click.daxcp", "tr[data-dax-mo]", function () { var k = this.getAttribute("data-dax-mo"); st.mo[k] = st.mo[k] === false; ve(); })
            .on("click.daxcp", "[data-dax-xemkc]", function (e) { e.stopPropagation(); var k = this.getAttribute("data-dax-xemkc"); st.mo[k] = !st.mo[k]; ve(); })
            .on("click.daxcp", "[data-dax-xemloc]", function () { st.tt = this.getAttribute("data-dax-xemloc"); st.mo = {}; ve(); var $b = $el.find("[data-dax-khung]"); if ($b.length) $b[0].scrollIntoView({ behavior: "smooth", block: "start" }); })
            .on("change.daxcp", "[data-dax-sel]", function () { st[this.getAttribute("data-dax-sel")] = this.value; ve(); })
            .on("change.daxcp", "[data-dax-ngay]", function () { st[this.getAttribute("data-dax-ngay")] = this.value; ve(); })
            .on("input.daxcp", "[data-dax-tim]", function () { st.tim = this.value; clearTimeout(hen); hen = setTimeout(ve, 250); })
            .on("click.daxcp", "[data-dax-tai]", function () { bo.xoa(); tai(); })
            .on("click.daxcp", "[data-dax-phong]", function () { phongTo($(this).closest("[data-dax-khung]")); })
            .on("click.daxcp", "[data-dax-chungminh]", function () { if (o.moChungMinh) o.moChungMinh(); })
            .on("click.daxcp", "[data-dax-tep]", function (e) {
                e.stopPropagation(); var p = this.getAttribute("data-dax-tep").split("|"), k2 = null;
                du.nhom.forEach(function (n) { n.dong.forEach(function (d) { d.kc.forEach(function (k) { if (String(k.Id) === p[1]) k2 = k; }); }); });
                if (k2 && window.sbXemTepDs) window.sbXemTepDs((k2.ListTepDinhKem || []).map(function (f) { return { Url: f.Url, Ten: f.TenFile, MoRong: f.TenMoRong, DoLon: f.DoLon }; }), +p[2] || 0, { nguon: "Chứng từ khoản chi" });
            })
            .on("click.daxcp", "[data-dax-dk]", function (e) {
                e.stopPropagation(); if (!du) return;
                dangKy(o, du, this.getAttribute("data-dax-dk") || null, function () { bo.xoa(); tai(); o.taiKpi && o.taiKpi(); });
            });
    }

    /* ================= POPUP ĐĂNG KÝ CHI PHÍ ================= */
    function dangKy(o, du, dongId, xong) {
        if (!du.keHoachId) { if (window.showErrorNotify) showErrorNotify("Dự án chưa có kế hoạch chi phí. Lập kế hoạch ở màn Kế hoạch chi phí trước khi đăng ký chi."); return; }
        var w = cuaSo("Đăng ký chi phí", "coins"), tep = [], dongs = [], phatSinh = false;
        du.nhom.forEach(function (n) { n.dong.forEach(function (d) { if (!d.ps) dongs.push({ n: n, d: d }); }); });
        var nhomKH = du.nhom.filter(function (n) { return n.id; });
        var kt = ngayD(o.ketThuc), con = kt ? soNgay(homNay(), kt) : null;
        w.$t.html("<div><div class='dax-csda'><i class='fas fa-folder' aria-hidden='true'></i><div><b>" + E(o.ten) + "</b><small>" + (o.ma ? "Mã dự án: " + E(o.ma) + " · " : "") + (kt ? "Hạn hoàn thành: " + dd(kt) + " " : "") + "</small>" +
            (con != null ? " <span class='dax-chip' data-t='" + (con < 0 ? "bad" : "ok") + "'>" + (con < 0 ? "Quá hạn " + (-con) + " ngày" : "Còn " + con + " ngày") + "</span>" : "") + "</div>" /* 07/12: không gắn QR ở đây — màn gọi (popup Xem dự án / khung Chi phí) đã có QR dự án, tránh trùng */ + "</div>" +   // 07/12: QR dự án cạnh tên
            "<section class='dax-buoc'><h4><span>1</span>Thông tin chung</h4><div class='dax-loai' role='radiogroup' aria-label='Loại đăng ký'><span>Loại đăng ký <em style='color:var(--color-danger,#d9534f);font-style:normal'>*</em></span>" +
            "<label class='is-chon'><input type='radio' name='daxLoai' value='kh' checked> Trong kế hoạch</label><label><input type='radio' name='daxLoai' value='ps'> Phát sinh ngoài kế hoạch</label><span class='dax-chip' data-t='warn' data-k='canduyet' hidden>Cần phê duyệt bổ sung</span></div>" +
            "<div class='dax-o c2'><div><label for='daxNhom'>Nhóm chi phí <em>*</em></label><select id='daxNhom'></select></div><div data-k='odong'><label for='daxDong'>Hạng mục kế hoạch <em>*</em></label><select id='daxDong'></select></div></div>" +
            "<div class='dax-o mt-2'><div><label for='daxNoiDung'>Nội dung chi phí <em>*</em></label><input id='daxNoiDung' maxlength='500' placeholder='Ví dụ: Thanh toán thuê máy scan A4 tháng 12/2026'></div></div></section>" +
            "<section class='dax-buoc'><h4><span>2</span>Chi tiết chi phí</h4><div class='dax-o c5'><div><label for='daxDvt'>ĐVT <em>*</em></label><input id='daxDvt' maxlength='50'></div><div><label for='daxSl'>Số lượng <em>*</em></label><input id='daxSl' type='number' min='0' step='any' inputmode='decimal'></div>" +
            "<div><label for='daxDg'>Đơn giá (đ) <em>*</em></label><input id='daxDg' type='text' inputmode='numeric' data-k='tien'></div><div><label for='daxTg'>Thời gian / Hệ số <em>*</em></label><input id='daxTg' type='number' min='0' step='any' value='1' inputmode='decimal' title='Số tháng / ngày / hệ số nhân'></div>" +
            "<div><label for='daxTt'>Thành tiền</label><input id='daxTt' readonly tabindex='-1'></div></div></section>" +
            "<section class='dax-buoc' data-k='doichieu'><h4><span>3</span>Đối chiếu kế hoạch</h4><div class='dax-doi'></div></section>" +
            "<section class='dax-buoc'><h4><span>4</span>Thông tin bổ sung</h4><div class='dax-o c4'><div><label for='daxNgay'>Ngày đề nghị chi <em>*</em></label><input id='daxNgay' type='date' value='" + iso(homNay()) + "'></div>" +
            "<div><label for='daxNcc'>Nhà cung cấp</label><input id='daxNcc' maxlength='200' placeholder='Tên nhà cung cấp'></div><div><label for='daxHt'>Hình thức thanh toán</label><select id='daxHt'><option>Chuyển khoản</option><option>Tiền mặt</option><option>Tạm ứng</option></select></div>" +
            "<div><label for='daxTrangThai'>Trạng thái đề nghị</label><select id='daxTrangThai'><option value='0'>Gửi phê duyệt</option><option value='1'>Đã chi</option></select></div></div>" +
            "<div class='dax-o mt-2'><div><label for='daxGhiChu'>Ghi chú / Lý do <em data-k='batbuoc' hidden>*</em></label><input id='daxGhiChu' maxlength='1000' placeholder='Mục đích, căn cứ chi'></div></div>" +
            "<div class='mt-2'><label class='d-block small font-weight-bold text-muted mb-1'><i class='fas fa-paperclip mr-1' aria-hidden='true'></i>Tài liệu đính kèm <span class='font-weight-normal'>(tối đa 10MB/tệp)</span></label><div class='dax-tep'></div><input type='file' multiple hidden data-k='file'></div></section></div>" +
            "<div><section class='dax-buoc'><h4><i class='fas fa-coins' style='color:var(--primary-color)' aria-hidden='true'></i>Tình hình ngân sách dự án</h4><ul class='dax-ns' data-k='ns'></ul></section>" +
            "<section class='dax-buoc' data-k='danhgia'><h4><i class='fas fa-check-circle' style='color:var(--color-success,#2e9d5b)' aria-hidden='true'></i>Đánh giá đề nghị</h4><ul class='dax-kiem'></ul></section>" +
            "<section class='dax-buoc'><h4><i class='fas fa-clipboard-list' style='color:var(--primary-color)' aria-hidden='true'></i>Quy trình phê duyệt</h4><ul class='dax-qt' data-k='qt'></ul></section></div>");
        w.$c.html("<button type='button' class='btn btn-light border' data-k='huy'><i class='fas fa-times mr-1' aria-hidden='true'></i>Hủy</button><button type='button' class='btn btn-primary' data-k='gui'><i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>Gửi phê duyệt</button>");
        var T = w.$t, nhomPS = null;
        function g(id) { return T.find("#" + id); }
        function soTien(s) { return N(String(s || "").replace(/[^\d]/g, "")); }
        function napNhom() {
            var ds = phatSinh ? (nhomPS || nhomKH.map(function (n) { return { Value: n.id, Text: n.ten }; })) : nhomKH.map(function (n) { return { Value: n.id, Text: n.ten }; });
            var cu = g("daxNhom").val();
            g("daxNhom").html("<option value=''>— Chọn nhóm chi phí —</option>" + ds.map(function (x) { return "<option value='" + E(x.Value) + "'>" + E(x.Text) + "</option>"; }).join(""));
            if (cu) g("daxNhom").val(cu);
        }
        function napDong() {
            var n = g("daxNhom").val(), l = dongs.filter(function (x) { return !n || String(x.n.id).toLowerCase() === String(n).toLowerCase(); });
            g("daxDong").html("<option value=''>— Chọn hạng mục —</option>" + l.map(function (x) { return "<option value='" + E(x.d.x.Id) + "'>" + E(x.d.x.NoiDungChi) + "</option>"; }).join(""));
        }
        function dongChon() { var id = g("daxDong").val(); return id ? dongs.filter(function (x) { return String(x.d.x.Id) === id; })[0] : null; }
        function chonDong(id) {
            var c = id ? dongs.filter(function (x) { return String(x.d.x.Id).toLowerCase() === String(id).toLowerCase(); })[0] : null; if (!c) return;
            g("daxNhom").val(c.n.id); napDong(); g("daxDong").val(c.d.x.Id); dienDong();
        }
        function dienDong() {
            var c = dongChon(); if (!c) return; var x = c.d.x;
            if (!g("daxNoiDung").val()) g("daxNoiDung").val(x.NoiDungChi);
            g("daxDvt").val(x.DVT || ""); g("daxSl").val(x.SoLuong != null ? x.SoLuong : ""); g("daxTg").val(x.ThoiGian || 1); g("daxDg").val(x.DonGia ? n0(x.DonGia) : "");
            tinh();
        }
        function thanhTien() { return N(g("daxSl").val()) * soTien(g("daxDg").val()) * (g("daxTg").val() === "" ? 1 : N(g("daxTg").val())); }
        function tinh() {
            var tt = thanhTien(), c = phatSinh ? null : dongChon();
            g("daxTt").val(tt ? n0(tt) + " đ" : "");
            // đối chiếu
            var $d = T.find("[data-k='doichieu']").toggle(!phatSinh);
            if (!phatSinh) {
                var x = c && c.d.x, khTT = x ? N(x.ThanhTien) : 0, daChi = c ? c.d.tt + c.d.cho : 0, conLai = khTT - daChi, cl = tt - conLai;
                $d.find(".dax-doi").html(c ? "<div><b><i class='far fa-file-alt mr-1' aria-hidden='true'></i>Kế hoạch</b>SL: " + n0(N(x.SoLuong) * (N(x.ThoiGian) || 1)) + " · Đơn giá: " + n0(x.DonGia) + " đ · Thành tiền: <b class='d-inline'>" + n0(khTT) + " đ</b>" + (daChi ? "<br>Đã chi / chờ duyệt: " + n0(daChi) + " đ · còn lại " + n0(conLai) + " đ" : "") + "</div>" +
                    "<div><b><i class='far fa-calendar-check mr-1' aria-hidden='true'></i>Thực tế (đề nghị)</b>SL: " + n0(N(g("daxSl").val()) * (N(g("daxTg").val()) || 1)) + " · Đơn giá: " + n0(soTien(g("daxDg").val())) + " đ · Thành tiền: <b class='d-inline'>" + n0(tt) + " đ</b></div>" +
                    "<div class='" + (cl > 0 ? "is-xau" : "is-tot") + "'><b>Chênh lệch</b>" + (cl > 0 ? "+" + n0(cl) + " đ (vượt)" : "0 đ (trong kế hoạch)") + "</div>" : "<div style='grid-column:1/-1'>Chọn hạng mục kế hoạch để đối chiếu.</div>");
            }
            // ngân sách
            var kh = du.tongKH, da = du.tongTT, sau = da + tt, conNS = kh - sau, tl = kh ? sau * 100 / kh : 0;
            T.find("[data-k='ns']").html("<li><span>Chi phí kế hoạch</span><b>" + n0(kh) + " đ</b></li><li><span>Đã chi (lũy kế)</span><b>" + n0(da) + " đ</b></li><li class='is-vang'><span>Đề nghị chi (khoản này)</span><b>" + n0(tt) + " đ</b></li>" +
                "<li class='is-dam'><span>Tổng sau đề nghị</span><b>" + n0(sau) + " đ</b></li><li class='is-dam " + (conNS >= 0 ? "is-con" : "is-am") + "'><span>Ngân sách còn lại</span><b>" + n0(conNS) + " đ</b></li><li><span>Tỷ lệ sử dụng</span><b>" + pt(tl) + "</b></li>" +
                "<li style='border:0;display:block'><div class='dax-thanhns'><u style='width:" + Math.min(100, tl).toFixed(1) + "%;background:" + (tl > 100 ? "var(--color-danger,#d9534f)" : "var(--primary-color)") + "'>" + pt(tl) + "</u></div></li>");
            // đánh giá
            var nd = ngayD(g("daxNgay").val()), bd = ngayD(o.batDau), x2 = c && c.d.x, kq = [];
            if (phatSinh) kq.push(["vua", "Phát sinh ngoài kế hoạch — cần phê duyệt bổ sung"]);
            else kq.push(c ? ["", "Thuộc kế hoạch " + (du.kh && du.kh.KeHoach && du.kh.KeHoach.TrangThai === 2 ? "đã duyệt" : "(kế hoạch chưa duyệt)")] : ["vua", "Chưa chọn hạng mục kế hoạch"]);
            if (x2) kq.push(soTien(g("daxDg").val()) > N(x2.DonGia) && N(x2.DonGia) ? ["xau", "Vượt đơn giá kế hoạch (" + n0(x2.DonGia) + " đ)"] : ["", "Không vượt đơn giá kế hoạch"]);
            kq.push(nd && (!bd || nd >= bd) && (!kt || nd <= kt) ? ["", "Trong thời gian thực hiện dự án"] : ["vua", "Ngày chi ngoài thời gian thực hiện dự án"]);
            kq.push(conNS >= 0 ? ["", "Ngân sách còn đủ để chi"] : ["xau", "Vượt ngân sách dự án " + n0(-conNS) + " đ"]);
            T.find("[data-k='danhgia'] .dax-kiem").html(kq.map(function (k) { return "<li class='" + (k[0] ? "is-" + k[0] : "") + "'><i class='fas fa-" + (k[0] === "xau" ? "times-circle" : k[0] === "vua" ? "exclamation-circle" : "check") + "' aria-hidden='true'></i>" + E(k[1]) + "</li>"; }).join(""));
            var daChiNgay = g("daxTrangThai").val() === "1";
            T.find("[data-k='qt']").html("<li><i class='fas fa-check is-xong' aria-hidden='true'></i><div><b>Đề nghị <small>(" + E(o.hoTen || o.user || "Người lập") + ")</small></b><small>Tạo và gửi: " + dd(homNay()) + "</small></div></li>" +
                "<li><i" + (daChiNgay ? " class='fas fa-check is-xong'" : "") + " aria-hidden='true'></i><div><b>Phê duyệt <small>(Kế toán / Quản trị tài chính)</small></b><small>" + (daChiNgay ? "Ghi nhận đã chi" : "Chờ duyệt") + "</small></div></li>" +
                "<li><i" + (daChiNgay ? " class='fas fa-check is-xong'" : "") + " aria-hidden='true'></i><div><b>Duyệt cuối <small>(CEO / Giám đốc)</small></b><small>" + (daChiNgay ? "—" : "Chờ phê duyệt") + "</small></div></li>");
            w.$c.find("[data-k='gui']").html(daChiNgay ? "<i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu đã chi" : "<i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>Gửi phê duyệt");
        }
        function veTep() {
            T.find(".dax-tep").html(tep.map(function (f, i) { return "<span><i class='far fa-file' aria-hidden='true'></i>" + E(f.name) + " <small>" + (f.size >= 1048576 ? (f.size / 1048576).toFixed(1) + " MB" : Math.max(1, Math.round(f.size / 1024)) + " KB") + "</small><button type='button' data-xoatep='" + i + "' aria-label='Bỏ tệp " + E(f.name) + "'><i class='fas fa-times' aria-hidden='true'></i></button></span>"; }).join("") +
                "<button type='button' class='dax-them' data-k='themtep'><i class='fas fa-plus mr-1' aria-hidden='true'></i>Thêm tệp</button>");
        }
        function themTep(fs) { [].forEach.call(fs || [], function (f) { if (f.size > 10 * 1048576) { window.showErrorNotify && showErrorNotify("Tệp " + E(f.name) + " lớn hơn 10MB."); return; } tep.push(f); }); veTep(); }
        napNhom(); napDong(); veTep(); tinh();
        if (dongId) chonDong(dongId);
        T.on("change", "input[name='daxLoai']", function () {
            phatSinh = this.value === "ps"; T.find(".dax-loai label").removeClass("is-chon"); $(this).closest("label").addClass("is-chon");
            T.find("[data-k='canduyet'],[data-k='batbuoc']").prop("hidden", !phatSinh); T.find("[data-k='odong']").toggle(!phatSinh);
            if (phatSinh) g("daxTrangThai").val("0");
            if (phatSinh && !nhomPS) SBDaXem._bo(o).nhom().done(function (l) { nhomPS = (l || []).map(function (x) { return { Value: x.Value || x.Id, Text: x.Text || x.TenGoi || x.Ten }; }).filter(function (x) { return x.Value; }); if (!nhomPS.length) nhomPS = null; napNhom(); });
            napNhom(); tinh();
        }).on("change", "#daxNhom", function () { if (!phatSinh) napDong(); tinh(); })
            .on("change", "#daxDong", dienDong)
            .on("input change", "#daxSl,#daxTg,#daxNgay,#daxTrangThai", tinh)
            .on("input", "#daxDg", function () { var v = soTien(this.value); this.value = v ? n0(v) : ""; tinh(); })
            .on("click", "[data-k='themtep']", function () { T.find("[data-k='file']").trigger("click"); })
            .on("change", "[data-k='file']", function () { themTep(this.files); this.value = ""; })
            .on("click", "[data-xoatep]", function () { tep.splice(+this.getAttribute("data-xoatep"), 1); veTep(); });
        T.on("dragover", function (e) { e.preventDefault(); }).on("drop", function (e) { var d = e.originalEvent.dataTransfer; if (d && d.files && d.files.length) { e.preventDefault(); themTep(d.files); } });
        w.$c.on("click", "[data-k='huy']", w.dong).on("click", "[data-k='gui']", function () {
            var c = phatSinh ? null : dongChon(), nhomId = g("daxNhom").val(), nd = $.trim(g("daxNoiDung").val()), tt = thanhTien(), ngay = g("daxNgay").val(), ly = $.trim(g("daxGhiChu").val());
            var thieu = !nhomId ? "Chọn nhóm chi phí." : !phatSinh && !c ? "Chọn hạng mục kế hoạch." : !nd ? "Nhập nội dung chi phí." : !$.trim(g("daxDvt").val()) ? "Nhập đơn vị tính." : !N(g("daxSl").val()) ? "Nhập số lượng." : !soTien(g("daxDg").val()) ? "Nhập đơn giá." : !ngay ? "Chọn ngày đề nghị chi." : phatSinh && !ly ? "Phát sinh ngoài kế hoạch cần ghi lý do." : "";
            if (thieu) { window.showErrorNotify ? showErrorNotify(thieu) : alert(thieu); return; }
            var $n = $(this).prop("disabled", true), thuMuc = tep.length ? (window.kendo ? kendo.guid() : String(Date.now())) : null;
            var ghiChu = [phatSinh ? "[Phát sinh ngoài kế hoạch]" : "", ly, $.trim(g("daxNcc").val()) ? "NCC: " + $.trim(g("daxNcc").val()) : "", "Thanh toán: " + g("daxHt").val()].filter(Boolean).join(" · ");
            var tenNhom = g("daxNhom").find("option:selected").text();
            function guiTep() {
                if (!tep.length) return $.Deferred().resolve().promise();
                var f = new FormData(); f.append("FolderName", thuMuc); tep.forEach(function (x) { f.append("file", x); });
                return $.ajax({ type: "POST", url: "/Home/UploadFile", data: f, contentType: false, processData: false }).then(function (r) { if (r && r.IsSuccess === false) return $.Deferred().reject(r.Message || "Không tải tệp lên được.").promise(); }, function () { return $.Deferred().reject("Không tải tệp lên được.").promise(); });
            }
            guiTep().then(function () {
                var ct = { Id: "00000000-0000-0000-0000-000000000000", KeHoachId: du.keHoachId, DongKeHoachId: c ? c.d.x.Id : "", NhomViecId: nhomId, TenNhomViec: tenNhom, NoiDungChi: nd, NgayChi: ngay, DVT: $.trim(g("daxDvt").val()),
                    SoLuong: N(g("daxSl").val()), ThoiGian: g("daxTg").val() === "" ? 1 : N(g("daxTg").val()), DonGiaChi: soTien(g("daxDg").val()), ThanhTienThucTe: tt, GhiChu: ghiChu.slice(0, 1000), TrangThaiId: +g("daxTrangThai").val() || 0 };
                if (thuMuc) { ct.FolderUpload = thuMuc; ct.TepDinhKemIDs = "[]"; ct.IsTepDinhKem = true; }
                return $.ajax({ url: "/GhiNhanChiPhiThucTeDuAn/Post", type: "POST", dataType: "json", data: { Id: du.keHoachId, IsEdit: true, DuAnId: o.duAnId, MaDuAn: o.ma || "", ChiTiets: [ct] } })
                    .then(function (r) { return r && r.IsSuccess ? r : $.Deferred().reject((r && r.Message) || "Chưa lưu được đề nghị chi.").promise(); }, function (x) { return $.Deferred().reject(x && x.status === 403 ? "Bạn chưa có quyền ghi nhận chi phí dự án." : "Không kết nối được máy chủ.").promise(); });
            }).done(function () {
                window.showSuccessNotify && showSuccessNotify(+g("daxTrangThai").val() ? "Đã ghi nhận khoản chi." : "Đã gửi đề nghị chi phí, chờ phê duyệt.");
                w.dong(); if (xong) xong();
            }).fail(function (m) { $n.prop("disabled", false); window.showErrorNotify ? showErrorNotify(E(m)) : alert(m); });
        });
        setTimeout(function () { g(dongId ? "daxNoiDung" : "daxNhom").trigger("focus"); }, 30);
    }

    /* ================= TAB HỒ SƠ ================= */
    /* ================= TAB HỒ SƠ (06/12 danh sách + 07/12/2026 theo hình Drive Smartbee) =================
       Giấy tờ lấy từ bộ hồ sơ dự án (/TheoDoiDuAn/HoSo); THEO DÕI từng giấy tờ (loại, số / ngày văn bản, người thực hiện, hạn, trạng thái, ghi chú)
       + KHỐI LƯỢNG LƯU TRỮ THEO ĐỊA BÀN qua /TheoDoiDuAn/HstdApi (sp_DUAN_HoSo_TheoDoi — DOCUMENTS/DuAn/hoso_theodoi_khoiluong_07-12.sql).
       Quyền dùng chung: xem = Xem «Hồ sơ dự án» / «Theo dõi dự án», ghi = Cập nhật (nút ghi ẩn khi không có quyền; BE kiểm thật).
       Ghi nào cũng lưu lịch sử + phục hồi theo lần. Trạng thái chưa đặt: có tệp = Hoàn thành, chưa có = Cần bổ sung; quá hạn tự tính. */
    var TT_HS = { HT: ["Hoàn thành", "ok"], DTH: ["Đang thực hiện", "info"], CBS: ["Cần bổ sung", "warn"], CD: ["Chờ duyệt", ""], QH: ["Quá hạn", "bad"] };
    var KL_COT = [["PhuLucDieuChinh", "Phụ lục điều chỉnh"], ["KiemTraTruoc", "Kiểm tra trước đây"], ["KiemTraMoi", "Kiểm tra mới nhất"], ["VinhVien", "Vĩnh viễn"], ["CoThoiHan", "Có thời hạn"], ["HoSoLoai", "Hồ sơ loại"]];
    function hstd(id, tt, obj) {
        return $.ajax({ url: "/TheoDoiDuAn/HstdApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify({ ThaoTac: tt, Json: JSON.stringify(obj || {}) }) })
            .then(function (r) { if (!r || r.IsSuccess === false) return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu hồ sơ.").promise(); var d = r.Data || {}; return d.B || d.b || []; },
                function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }
    var daCssHs = false;
    function cssHs() {
        if (daCssHs) return; daCssHs = true;
        $("<style id='sbDaXemHsCss'>").text([
            ".dax-hsthanh{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin:0 0 10px}.dax-hsthanh .btn{min-height:41px;min-width:max-content}",
            ".dax-loc select[data-dax-sel]{min-width:150px}",
            ".dax-ng{display:inline-flex;align-items:center;gap:6px;white-space:nowrap;max-width:190px}.dax-ng span{overflow:hidden;text-overflow:ellipsis}.dax-ttin li .dax-ng span{min-width:0;color:inherit}.dax-ttin li .dax-chip{min-width:0}.dax-ttin li .dax-ng span.dax-av{color:var(--primary-color)}",
            ".dax-av{flex:0 0 26px;width:26px;height:26px;border-radius:50%;object-fit:cover;background:var(--primary-color-soft,#eef3f9);color:var(--primary-color);display:inline-flex;align-items:center;justify-content:center;font-size:11px;font-weight:700}",
            ".dax-hsdem{display:flex;flex-wrap:wrap;gap:6px 16px}.dax-hsdem b{font-weight:700}",
            ".dax-bang td.dax-chk,.dax-bang th.dax-chk{width:40px;text-align:center}.dax-bang input[type=checkbox]{width:18px;height:18px;vertical-align:middle}",
            ".dax-qh{color:var(--color-danger,#d9534f);font-weight:600}",
            ".dax-hsf{display:grid;grid-template-columns:1fr 1fr;gap:10px 12px}.dax-hsf label{display:flex;flex-direction:column;gap:4px;font-size:13px;font-weight:600;margin:0}",
            ".dax-hsf label.full{grid-column:1/-1}.dax-hsf input,.dax-hsf select,.dax-hsf textarea{min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:6px 10px;font-weight:400;font-size:13.5px;background:var(--bg-card, #fff);width:100%}",
            ".dax-hsf textarea{min-height:90px;resize:vertical}@media (max-width:767.98px){.dax-hsf{grid-template-columns:1fr}}",
            ".dax-hscs .dax-csthan{grid-template-columns:minmax(0,1fr)!important}.dax-hscs .dax-cs{width:min(760px,100%)}",
            ".dax-kl td input{width:100%;min-width:84px;min-height:36px;border:1px solid var(--border-color-second, #ced4da);border-radius:6px;padding:3px 6px;text-align:right;font-size:13px;background:var(--bg-card, #fff)}",
            ".dax-kl td input.dax-klten{text-align:left;min-width:150px}.dax-kl tr.dax-tong td{font-weight:700;background:var(--primary-color-soft,#eef3f9)}",
            ".dax-kl td.dax-am{color:var(--color-danger,#d9534f);font-weight:600}.dax-kl th{text-align:right}.dax-kl th:nth-child(-n+2){text-align:left}",
            ".dax-klduoi{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:12px;margin-top:12px}@media (max-width:991.98px){.dax-klduoi{grid-template-columns:minmax(0,1fr)}}",
            ".dax-klso{font-size:22px;font-weight:700;color:var(--primary-color)}.dax-klch{display:grid;grid-template-columns:1fr 1fr;gap:10px;padding:10px 12px}"
        ].join("")).appendTo("head");
    }
    function avatar(ten, anh) {
        var chu = String(ten || "?").trim().split(/\s+/).pop().charAt(0).toUpperCase() || "?";
        return anh ? "<img class='dax-av' src='" + E(anh) + "' alt='' onerror=\"this.outerHTML='<span class=dax-av>" + E(chu).replace(/'/g, "") + "</span>'\">" : "<span class='dax-av' aria-hidden='true'>" + E(chu) + "</span>";
    }
    function tabHoSo($el, o, bo) {
        cssHs();
        var ds = [], ng = [], kl = [], klch = { HopMoiMet: 10, TyLeSoHoa: 80, GhiChu: "" }, sua = false, loiTd = "", klBan = false,
            st = { tim: "", gd: "", tt: "", ng: "", han: "", chon: 0, trang: 1, co: 10, theoBo: false, xem: "ds", don: "m", tick: {} };
        $el.html(DANG("Đang đọc hồ sơ dự án…"));
        function napTd() {
            return hstd("hstd-doc", "DS", { DuAnId: o.duAnId }).then(function (b) {
                loiTd = ""; ng = b[1] || []; kl = (b[2] || []).map(function (x) { return $.extend({}, x); }); klch = (b[3] || [])[0] || klch; klBan = false;
                var m = {}; (b[0] || []).forEach(function (t) { m[t.KhoaMuc] = t; });
                ds.forEach(function (x) { x.td = m[x.khoa] || {}; });
            }, function (e) { loiTd = e; ds.forEach(function (x) { x.td = x.td || {}; }); return $.Deferred().resolve().promise(); });
        }
        setTimeout(function () {
            $.when(bo.hs(), $.ajax({ url: "/TheoDoiDuAn/HstdQuyen", cache: false, global: false, dataType: "json" }).then(null, function () { return $.Deferred().resolve(null).promise(); })).done(function (d, q) {
                q = $.isArray(q) ? q[0] : q; sua = !!(q && q.Data && q.Data.Sua);
                ds = []; var stt = 0;
                ((d && d.Nhom) || []).forEach(function (n) { (n.Muc || []).forEach(function (m) {
                    stt++; var theo = String(m.BieuMauId || "").indexOf("00000000-0000") !== 0;
                    ds.push({ ma: "HS-" + ("00" + stt).slice(-3), ten: m.Ten, gd: n.Ten, tep: m.Tep || [], mau: m.UrlMau, tenMau: m.TenTepMau, theo: theo,
                        khoa: theo ? String(m.BieuMauId).toLowerCase() : "T:" + String(m.Ten || "").trim().slice(0, 440), td: {} });
                }); });
                o.soHoSo = ds.length; o.capNhatDem && o.capNhatDem();
                napTd().always(ve);
            }).fail(function (t) { $el.html(TRONG(t, "exclamation-circle")); });
        }, 0);
        function ttCua(x) {
            var t = x.td.TrangThai || (x.tep.length ? "HT" : "CBS"), h = ngayD(x.td.HanHoanThanh);
            return t !== "HT" && h && h < homNay() ? "QH" : t;
        }
        function nguoiCua(id) { id = String(id || "").toLowerCase(); return ng.filter(function (n) { return String(n.Id).toLowerCase() === id; })[0] || null; }
        function loc() {
            var t = chuan(st.tim), hn = homNay(), h7 = new Date(hn); h7.setDate(h7.getDate() + 7);
            return ds.filter(function (x) {
                var h = ngayD(x.td.HanHoanThanh), tt = ttCua(x);
                return (!st.gd || x.gd === st.gd) && (!st.tt || tt === st.tt) &&
                    (!st.ng || (st.ng === "chua" ? !x.td.NguoiThucHienId : String(x.td.NguoiThucHienId || "").toLowerCase() === st.ng)) &&
                    (!st.han || (st.han === "qua" ? tt === "QH" : st.han === "7" ? h && h >= hn && h <= h7 && tt !== "HT" : !h)) &&
                    (!t || chuan(x.ma + " " + x.ten + " " + x.gd + " " + (x.td.LoaiHoSo || "") + " " + (x.td.SoVanBan || "") + " " + (x.td.NguoiThucHien || "") + " " + x.tep.map(function (f) { return f.TenFile; }).join(" ")).indexOf(t) >= 0);
            });
        }
        function chip(tt) { var c = TT_HS[tt] || ["—", ""]; return "<span class='dax-chip' data-t='" + c[1] + "'>" + c[0] + "</span>"; }
        function gat() { return ""; }   // 07/12: bỏ nút gạt «Khối lượng lưu trữ» — đã chuyển sang «Khối lượng thi công dự án» (Chấm công – Sản lượng dự án)
        function ve() {
            if (st.theoBo) return;
            var l = loc(), so = Math.max(1, Math.ceil(l.length / st.co)); st.trang = Math.min(st.trang, so);
            var trang = l.slice((st.trang - 1) * st.co, st.trang * st.co), gds = [], dem = { HT: 0, DTH: 0, CBS: 0, CD: 0, QH: 0 }, ngCo = {};
            ds.forEach(function (x) { if (gds.indexOf(x.gd) < 0) gds.push(x.gd); dem[ttCua(x)]++; if (x.td.NguoiThucHienId) ngCo[String(x.td.NguoiThucHienId).toLowerCase()] = x.td.NguoiThucHien || "?"; });
            var chon = l[st.chon] || null, soTick = Object.keys(st.tick).length;
            var h = "<div class='dax-hs'><section class='dax-hop' data-dax-khung><div class='dax-dau'><h3><i class='fas fa-folder-open' aria-hidden='true'></i>Hồ sơ dự án<small>" + dem.HT + "/" + ds.length + " hoàn thành</small></h3><div class='dax-nut'>" +
                "<button type='button' class='btn btn-primary' data-dax-theobo><i class='fas fa-plus mr-1' aria-hidden='true'></i>Thêm hồ sơ / tải tệp</button>" +
                (sua ? "<button type='button' class='btn btn-light border' data-dax-import><i class='fas fa-file-import mr-1' aria-hidden='true'></i>Import bằng Excel</button>" : "") +
                "<button type='button' class='btn btn-light border' data-dax-xuat><i class='fas fa-file-excel mr-1' aria-hidden='true'></i>Xuất Excel</button>" +
                // 13/12/2026: lối vào «Kho hồ sơ dự án» (mọi tệp của dự án xếp theo danh mục, đọc số văn bản / ngày / trạng thái theo dõi ở đây) — ẩn khi không có quyền (sbAnKhongQuyen)
                "<a class='btn btn-light border' href='/HoSoDuAn/KhoHoSoDuAn?duAnId=" + encodeURIComponent(o.duAnId) + "' target='_blank' rel='noopener'><i class='fas fa-archive mr-1' aria-hidden='true'></i>Kho hồ sơ</a>" +
                (sua ? "<button type='button' class='btn btn-light border' data-dax-hl='pc'><i class='fas fa-user-plus mr-1' aria-hidden='true'></i>Phân công hàng loạt" + (soTick ? " (" + soTick + ")" : "") + "</button>" +
                    "<button type='button' class='btn btn-light border' data-dax-hl='tt'><i class='fas fa-tasks mr-1' aria-hidden='true'></i>Cập nhật trạng thái" + (soTick ? " (" + soTick + ")" : "") + "</button>" : "") +
                (sua ? "<button type='button' class='btn btn-light border' data-dax-ls title='Lịch sử cập nhật + phục hồi'><i class='fas fa-history' aria-hidden='true'></i><span class='sr-only'>Lịch sử</span></button>" : "") +
                "<div class='dax-gat' role='group' aria-label='Cách xem'><button type='button' aria-pressed='true' title='Danh sách'><i class='fas fa-list' aria-hidden='true'></i><span class='sr-only'>Danh sách</span></button><button type='button' aria-pressed='false' data-dax-theobo title='Theo bộ hồ sơ'><i class='fas fa-th-large' aria-hidden='true'></i><span class='sr-only'>Theo bộ hồ sơ</span></button></div></div></div>" +
                (loiTd ? "<div class='dax-bcdang' style='margin:0 0 10px'><i class='fas fa-info-circle' aria-hidden='true'></i>Chưa đọc được phần theo dõi (người thực hiện / hạn): " + E(loiTd) + "</div>" : "") +
                "<div class='dax-loc'><input type='search' data-dax-tim placeholder='Tìm mã, tên, loại, số văn bản, người…' aria-label='Tìm hồ sơ' value='" + E(st.tim) + "'>" +
                "<select data-dax-sel='gd' aria-label='Giai đoạn'><option value=''>Giai đoạn: Tất cả</option>" + gds.map(function (k) { return "<option" + (st.gd === k ? " selected" : "") + ">" + E(k) + "</option>"; }).join("") + "</select>" +
                "<select data-dax-sel='tt' aria-label='Trạng thái'><option value=''>Trạng thái: Tất cả</option>" + Object.keys(TT_HS).map(function (k) { return "<option value='" + k + "'" + (st.tt === k ? " selected" : "") + ">" + TT_HS[k][0] + "</option>"; }).join("") + "</select>" +
                "<select data-dax-sel='ng' aria-label='Người thực hiện'><option value=''>Người thực hiện: Tất cả</option><option value='chua'" + (st.ng === "chua" ? " selected" : "") + ">Chưa phân công</option>" + Object.keys(ngCo).map(function (k) { return "<option value='" + k + "'" + (st.ng === k ? " selected" : "") + ">" + E(ngCo[k]) + "</option>"; }).join("") + "</select>" +
                "<select data-dax-sel='han' aria-label='Hạn hoàn thành'><option value=''>Hạn: Tất cả</option><option value='qua'" + (st.han === "qua" ? " selected" : "") + ">Quá hạn</option><option value='7'" + (st.han === "7" ? " selected" : "") + ">Đến hạn trong 7 ngày</option><option value='chua'" + (st.han === "chua" ? " selected" : "") + ">Chưa đặt hạn</option></select></div>";
            if (!ds.length) h += TRONG("Dự án chưa có bộ hồ sơ. Bấm «Thêm hồ sơ / tải tệp» để lấy từ hồ sơ mẫu.", "folder-plus");
            else if (!l.length) h += TRONG("Không có hồ sơ phù hợp bộ lọc");
            else h += "<div class='dax-cuon'><table class='dax-bang'><thead><tr>" + (sua ? "<th class='dax-chk'><input type='checkbox' data-dax-tickall aria-label='Chọn tất cả hồ sơ đang lọc'" + (l.length && l.every(function (x) { return st.tick[x.khoa]; }) ? " checked" : "") + "></th>" : "") +
                "<th>Mã HS</th><th>Tên hồ sơ / văn bản</th><th>Loại hồ sơ</th><th>Ngày văn bản</th><th>Người thực hiện</th><th>Hạn hoàn thành</th><th class='giua'>Đính kèm</th><th class='giua'>Trạng thái</th><th class='giua'>Thao tác</th></tr></thead><tbody>" +
                trang.map(function (x, i) {
                    var vt = (st.trang - 1) * st.co + i, tt = ttCua(x);
                    return "<tr data-dax-hs='" + vt + "' class='" + (vt === st.chon ? "dax-chon" : "") + "' tabindex='0'>" + (sua ? "<td class='dax-chk'><input type='checkbox' data-dax-tick='" + E(x.khoa) + "' aria-label='Chọn " + E(x.ten) + "'" + (st.tick[x.khoa] ? " checked" : "") + "></td>" : "") +
                        "<td class='dax-ma'>" + x.ma + "</td><td class='dax-ten'><i class='far fa-file-alt text-muted mr-2' aria-hidden='true'></i>" + E(x.ten) + "<div><small class='text-muted'>" + E(x.gd) + (x.td.SoVanBan ? " · Số " + E(x.td.SoVanBan) : "") + "</small></div></td>" +
                        "<td>" + E(x.td.LoaiHoSo || "—") + "</td><td>" + (dd(x.td.NgayVanBan) || "—") + "</td>" +
                        "<td>" + (x.td.NguoiThucHienId ? "<span class='dax-ng'>" + avatar(x.td.NguoiThucHien, x.td.AnhDaiDien) + "<span>" + E(x.td.NguoiThucHien || "") + "</span></span>" : "<span class='text-muted'>Chưa phân công</span>") + "</td>" +
                        "<td" + (tt === "QH" ? " class='dax-qh'" : "") + ">" + (dd(x.td.HanHoanThanh) || "—") + "</td>" +
                        "<td class='giua'><i class='fas fa-paperclip text-muted' aria-hidden='true'></i> " + x.tep.length + "</td><td class='giua'>" + chip(tt) + "</td>" +
                        "<td class='giua text-nowrap'>" + (x.tep.length ? "<button type='button' class='btn btn-link p-0' data-dax-xemhs='" + vt + "' title='Xem tệp' aria-label='Xem tệp'><i class='fas fa-eye' aria-hidden='true'></i></button>" : "") +
                        (window.sbChiaSeTep && x.tep.length ? " <button type='button' class='btn btn-link p-0 ml-2' data-dax-chiase='" + vt + "' title='Chia sẻ' aria-label='Chia sẻ'><i class='fas fa-share-alt' aria-hidden='true'></i></button>" : "") +
                        (sua ? " <button type='button' class='btn btn-link p-0 ml-2' data-dax-suahs='" + vt + "' title='Cập nhật hồ sơ' aria-label='Cập nhật hồ sơ'><i class='fas fa-pen' aria-hidden='true'></i></button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table></div>";
            h += "<div class='dax-phantrang'><span class='dax-hsdem'><span>Tổng: <b>" + ds.length + "</b></span><span>Đã hoàn thành: <b>" + dem.HT + "</b></span><span>Đang thực hiện: <b>" + dem.DTH + "</b></span><span>Cần bổ sung: <b>" + dem.CBS + "</b></span><span>Chờ duyệt: <b>" + dem.CD + "</b></span><span class='dax-qh'>Quá hạn: <b>" + dem.QH + "</b></span></span>" +
                (so > 1 ? "<span class='dax-nut'><button type='button' class='btn btn-light border' data-dax-trang='" + (st.trang - 1) + "'" + (st.trang <= 1 ? " disabled" : "") + " aria-label='Trang trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button><span>Trang " + st.trang + "/" + so + "</span><button type='button' class='btn btn-light border' data-dax-trang='" + (st.trang + 1) + "'" + (st.trang >= so ? " disabled" : "") + " aria-label='Trang sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></span>" : "") + "</div></section>";
            h += "<section class='dax-hop dax-xem'><div class='dax-dau'><h3><i class='far fa-file-pdf' aria-hidden='true'></i>" + (chon && chon.tep.length ? E(chon.tep[0].TenFile + (chon.tep[0].TenMoRong || "")) : "Xem tệp") + "</h3></div><div class='dax-xemvao' data-k='xemvao'>" +
                (chon && chon.tep.length ? "" : TRONG(chon ? "Hồ sơ này chưa có tệp" : "Chọn một hồ sơ để xem", "file")) + "</div>" +
                (chon ? "<div class='dax-dau' style='border-top:1px solid rgba(0,0,0,.06)'><h3><i class='fas fa-info-circle' aria-hidden='true'></i>Thông tin hồ sơ</h3>" + (sua ? "<div class='dax-nut'><button type='button' class='btn btn-light border' data-dax-suahs='" + st.chon + "'><i class='fas fa-pen mr-1' aria-hidden='true'></i>Cập nhật</button></div>" : "") + "</div><ul class='dax-ttin'><li><span>Mã hồ sơ</span><b>" + chon.ma + "</b></li><li><span>Bộ hồ sơ</span>" + E(chon.gd) + "</li>" +
                    (chon.td.LoaiHoSo ? "<li><span>Loại hồ sơ</span>" + E(chon.td.LoaiHoSo) + "</li>" : "") + (chon.td.SoVanBan || chon.td.NgayVanBan ? "<li><span>Số / ngày VB</span>" + E(chon.td.SoVanBan || "—") + " · " + (dd(chon.td.NgayVanBan) || "—") + "</li>" : "") +
                    "<li><span>Người thực hiện</span>" + (chon.td.NguoiThucHienId ? "<span class='dax-ng'>" + avatar(chon.td.NguoiThucHien, chon.td.AnhDaiDien) + "<span>" + E(chon.td.NguoiThucHien || "") + "</span></span>" : "Chưa phân công") + "</li>" +
                    "<li><span>Hạn hoàn thành</span>" + (dd(chon.td.HanHoanThanh) || "—") + "</li><li><span>Trạng thái</span>" + chip(ttCua(chon)) + "</li>" +
                    "<li><span>Số tệp</span>" + chon.tep.length + (chon.tep.length ? " (" + (chon.tep.reduce(function (a, f) { return a + N(f.DoLon); }, 0) / 1048576).toFixed(2) + " MB)" : "") + "</li>" +
                    (chon.td.NgayTao ? "<li><span>Ngày tạo</span>" + dd(chon.td.NgayTao) + "</li>" : "") + (chon.td.NgaySua ? "<li><span>Cập nhật</span>" + dd(chon.td.NgaySua) + " · " + E(chon.td.NguoiSua || "") + "</li>" : "") +
                    (chon.td.GhiChu || (chon.tep[0] && chon.tep[0].GhiChu) ? "<li><span>Ghi chú</span>" + E(chon.td.GhiChu || chon.tep[0].GhiChu) + "</li>" : "") + (chon.mau ? "<li><span>Tệp mẫu</span><a href='" + E(chon.mau) + "' target='_blank' rel='noopener'>" + E(chon.tenMau || "Tải mẫu") + "</a></li>" : "") + "</ul>" : "") + "</section></div>";
            var dangTim = $el.find("[data-dax-tim]").is(":focus");
            $el.html(h);
            if (dangTim) { var i2 = $el.find("[data-dax-tim]")[0]; i2.focus(); i2.setSelectionRange(i2.value.length, i2.value.length); }
            if (chon && chon.tep.length && window.sbXemTepDs) { try { window.sbXemTepDs(tepDs(chon), 0, { vao: $el.find("[data-k='xemvao']")[0], nguon: "Hồ sơ dự án" }); } catch (e) { } }
        }
        function tepDs(x) { return x.tep.map(function (f) { return { Url: f.Url, Ten: f.TenFile, MoRong: f.TenMoRong, DoLon: f.DoLon, Id: f.Id }; }); }
        function theoBo() {
            st.theoBo = true; var $b = $("<div>");
            $el.html("<div class='dax-dau' style='padding:0 0 10px'><button type='button' class='btn btn-light border' data-dax-ds><i class='fas fa-list mr-1' aria-hidden='true'></i>Về danh sách hồ sơ</button></div>").append($b);
            if (window.sbHoSo) window.sbHoSo($b, { duAnId: o.duAnId, goc: "/TheoDoiDuAn", ten: o.ten, daLuu: function () { bo.xoa(); } }); else $b.html(TRONG("Chưa nạp được màn hồ sơ"));
        }
        /* ---- ghi: một hồ sơ / hàng loạt / import — cùng thao tác LUU (chỉ ghi các trường trong Truong) ---- */
        function luu(dong, truong, ly) {
            return hstd("hstd-ghi", "LUU", { DuAnId: o.duAnId, Truong: truong, ThaoTac: ly, Dong: dong }).then(function (b) {
                var r = (b[0] || [])[0] || {}; bao(r.SoThayDoi ? "Đã cập nhật " + r.SoThayDoi + " hồ sơ." : "Không có thay đổi.", "ok");
                return napTd().then(ve);
            }, function (e) { bao(e); return $.Deferred().reject(e).promise(); });
        }
        function oNguoi(gt) {
            return "<select data-f='NguoiThucHienId'><option value=''>— Chưa phân công —</option>" + ng.map(function (n) { return "<option value='" + E(n.Id) + "'" + (String(gt || "").toLowerCase() === String(n.Id).toLowerCase() ? " selected" : "") + ">" + E((n.HoTen || n.UserName) + (n.TrongDuAn ? " · trong dự án" : "")) + "</option>"; }).join("") + "</select>";
        }
        function oTT(gt, coTrong) { return "<select data-f='TrangThai'>" + (coTrong ? "<option value=''>— Tự xác định theo tệp —</option>" : "") + ["DTH", "CBS", "CD", "HT"].map(function (k) { return "<option value='" + k + "'" + (gt === k ? " selected" : "") + ">" + TT_HS[k][0] + "</option>"; }).join("") + "</select>"; }
        function giaTri(m) { var o2 = {}; m.$t.find("[data-f]").each(function () { o2[this.getAttribute("data-f")] = $.trim(this.value); }); return o2; }
        function nutLuu(m, f) {
            m.$c.html("<button type='button' class='btn btn-light border' data-huy>Huỷ</button><button type='button' class='btn btn-primary' data-luu><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu</button>");
            m.$c.find("[data-huy]").on("click", m.dong);
            m.$c.find("[data-luu]").on("click", function () { var $b = $(this).prop("disabled", true); f().done(m.dong).always(function () { $b.prop("disabled", false); }); });
            m.$m.on("keydown", function (e) { if ((e.ctrlKey || e.metaKey) && (e.key === "s" || e.key === "S")) { e.preventDefault(); m.$c.find("[data-luu]").trigger("click"); } });
        }
        function suaMot(x) {
            var m = cuaSo("Cập nhật hồ sơ · " + x.ma, "pen"); m.$m.addClass("dax-hscs");
            m.$t.html("<div class='dax-hsf'><label class='full'>Tên hồ sơ<input type='text' value='" + E(x.ten) + "' readonly></label>" +
                "<label>Loại hồ sơ<input type='text' data-f='LoaiHoSo' maxlength='200' list='daxLoaiHs' value='" + E(x.td.LoaiHoSo || "") + "'></label><datalist id='daxLoaiHs'>" + uniq(ds.map(function (y) { return y.td.LoaiHoSo; })).map(function (t) { return "<option>" + E(t) + "</option>"; }).join("") + "</datalist>" +
                "<label>Số văn bản<input type='text' data-f='SoVanBan' maxlength='100' value='" + E(x.td.SoVanBan || "") + "'></label>" +
                "<label>Ngày văn bản<input type='date' data-f='NgayVanBan' value='" + E(String(x.td.NgayVanBan || "").slice(0, 10)) + "'></label>" +
                "<label>Hạn hoàn thành<input type='date' data-f='HanHoanThanh' value='" + E(String(x.td.HanHoanThanh || "").slice(0, 10)) + "'></label>" +
                "<label>Người thực hiện" + oNguoi(x.td.NguoiThucHienId) + "</label><label>Trạng thái" + oTT(x.td.TrangThai || "", true) + "</label>" +
                "<label class='full'>Ghi chú<textarea data-f='GhiChu' maxlength='1000'>" + E(x.td.GhiChu || "") + "</textarea></label></div>");
            nutLuu(m, function () { var v = giaTri(m); v.KhoaMuc = x.khoa; v.TenMuc = x.ten; return luu([v], null, "Cập nhật hồ sơ"); });
        }
        function uniq(a) { var r = []; a.forEach(function (t) { t = $.trim(t || ""); if (t && r.indexOf(t) < 0) r.push(t); }); return r.sort(); }
        function dsApDung() { var k = Object.keys(st.tick); return k.length ? ds.filter(function (x) { return st.tick[x.khoa]; }) : loc(); }
        function hangLoat(loai) {
            var dsx = dsApDung(); if (!dsx.length) return bao("Không có hồ sơ nào để cập nhật.");
            var m = cuaSo(loai === "pc" ? "Phân công hàng loạt" : "Cập nhật trạng thái hàng loạt", loai === "pc" ? "user-plus" : "tasks"); m.$m.addClass("dax-hscs");
            m.$t.html("<div class='dax-bcdang' style='margin:0'><i class='fas fa-info-circle' aria-hidden='true'></i>Áp dụng cho <b>" + dsx.length + "</b> hồ sơ " + (Object.keys(st.tick).length ? "đã chọn" : "đang hiện theo bộ lọc") + ".</div>" +
                "<div class='dax-hsf'>" + (loai === "pc" ? "<label>Người thực hiện" + oNguoi("") + "</label><label>Hạn hoàn thành <small class='text-muted'>(trống = giữ hạn cũ)</small><input type='date' data-f='HanHoanThanh'></label>" : "<label class='full'>Trạng thái" + oTT("DTH", false) + "</label>") + "</div>" +
                "<ul class='dax-ttin' style='max-height:220px;overflow:auto'>" + dsx.slice(0, 200).map(function (x) { return "<li><span>" + x.ma + "</span>" + E(x.ten) + "</li>"; }).join("") + (dsx.length > 200 ? "<li><span>…</span>và " + (dsx.length - 200) + " hồ sơ khác</li>" : "") + "</ul>");
            nutLuu(m, function () {
                var v = giaTri(m), truong = loai === "pc" ? "NguoiThucHienId" + (v.HanHoanThanh ? ",HanHoanThanh" : "") : "TrangThai";
                return luu(dsx.map(function (x) { return $.extend({ KhoaMuc: x.khoa, TenMuc: x.ten }, v); }), truong, loai === "pc" ? "Phân công hàng loạt" : "Cập nhật trạng thái hàng loạt").done(function () { st.tick = {}; ve(); });
            });
        }
        function lichSu() {
            var m = cuaSo("Lịch sử cập nhật hồ sơ", "history"); m.$m.addClass("dax-hscs"); m.$t.html(DANG()); m.$c.html("<button type='button' class='btn btn-light border' data-huy>Đóng</button>"); m.$c.find("[data-huy]").on("click", m.dong);
            hstd("hstd-doc", "LS", { DuAnId: o.duAnId }).done(function (b) {
                var r = b[0] || [], lo = {}, thuTu = [];
                r.forEach(function (x) { if (!lo[x.Lo]) { lo[x.Lo] = []; thuTu.push(x.Lo); } lo[x.Lo].push(x); });
                if (!thuTu.length) return m.$t.html(TRONG("Chưa có lần cập nhật nào", "history"));
                function ten(j) { try { j = JSON.parse(j || "{}"); } catch (e) { j = {}; } var n = nguoiCua(j.NguoiThucHienId); return [(TT_HS[j.TrangThai] || ["Tự xác định"])[0], n ? (n.HoTen || n.UserName) : "chưa phân công", j.HanHoanThanh ? "hạn " + dd(j.HanHoanThanh) : ""].filter(Boolean).join(" · "); }
                m.$t.html("<table class='dax-bang'><thead><tr><th>Thời gian</th><th>Người</th><th>Thao tác</th><th>Hồ sơ</th><th>Trước → sau</th><th></th></tr></thead><tbody>" + thuTu.map(function (k) {
                    var a = lo[k]; return "<tr><td class='text-nowrap'>" + dd(a[0].Ngay) + " " + String(a[0].Ngay || "").slice(11, 16) + "</td><td>" + E(a[0].Nguoi) + "</td><td>" + E(a[0].ThaoTac) + "</td><td>" + a.length + " hồ sơ<div><small class='text-muted'>" + E(a.slice(0, 3).map(function (x) { return x.TenMuc || x.KhoaMuc; }).join("; ")) + (a.length > 3 ? "…" : "") + "</small></div></td>" +
                        "<td><small>" + E(ten(a[0].Truoc)) + " → " + E(ten(a[0].Sau)) + (a.length > 1 ? " …" : "") + "</small></td><td class='text-nowrap'><button type='button' class='btn btn-light border' data-ph='" + E(k) + "'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi</button></td></tr>";
                }).join("") + "</tbody></table>");
                m.$t.find("[data-ph]").on("click", function () {
                    if (!confirm("Đưa các hồ sơ của lần này về giá trị trước khi cập nhật?")) return;
                    var $b = $(this).prop("disabled", true);
                    hstd("hstd-ghi", "PHUCHOI", { DuAnId: o.duAnId, Lo: this.getAttribute("data-ph") }).done(function () { bao("Đã phục hồi.", "ok"); m.dong(); napTd().then(ve); }).fail(function (e) { bao(e); $b.prop("disabled", false); });
                });
            }).fail(function (e) { m.$t.html(TRONG(e, "exclamation-circle")); });
        }
        /* ---- import Excel: khớp theo Mã HS hoặc tên; cột nhận theo tiêu đề (như tệp «Xuất Excel») ---- */
        var _z3 = null;
        function jz() { if (_z3) return Promise.resolve(_z3); return fetch("/theme/plugins/jszip/jszip.min.js").then(function (r) { return r.text(); }).then(function (src) { var mm = { exports: {} }; (new Function("module", "exports", "define", "window", src))(mm, mm.exports, undefined, {}); _z3 = mm.exports; return _z3; }); }
        function xmlT(s) { var out = "", re = /<t[^>]*>([\s\S]*?)<\/t>/g, mm; while ((mm = re.exec(s))) out += mm[1]; return out.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, "&"); }
        function docXlsx(file) {   // sheet đầu → mảng hàng (mảng ô)
            return file.arrayBuffer().then(function (buf) { return jz().then(function (Z) { return Z.loadAsync(buf); }); }).then(function (z) {
                var ss = z.file("xl/sharedStrings.xml"), sh = z.file("xl/worksheets/sheet1.xml") || z.file(Object.keys(z.files).filter(function (k) { return /^xl\/worksheets\/sheet\d+\.xml$/.test(k); }).sort()[0]);
                if (!sh) throw new Error("Không phải file Excel (.xlsx).");
                return Promise.all([ss ? ss.async("string") : "", sh.async("string")]).then(function (a) {
                    var sst = [], rs = /<si>([\s\S]*?)<\/si>/g, x; while ((x = rs.exec(a[0]))) sst.push(xmlT(x[1]));
                    var hang = {}, re = /<c r="([A-Z]+)(\d+)"([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g, mm;
                    while ((mm = re.exec(a[1]))) {
                        var c = 0; for (var i = 0; i < mm[1].length; i++) c = c * 26 + mm[1].charCodeAt(i) - 64;
                        var t = (/t="(\w+)"/.exec(mm[3]) || [])[1], body = mm[4] || "", v = /<v>([\s\S]*?)<\/v>/.exec(body);
                        var g = t === "inlineStr" ? xmlT(body) : !v ? "" : t === "s" ? sst[+v[1]] : t === "str" ? v[1] : +v[1];
                        (hang[+mm[2]] = hang[+mm[2]] || [])[c - 1] = g;
                    }
                    return Object.keys(hang).map(Number).sort(function (p, q) { return p - q; }).map(function (k) { return hang[k]; });
                });
            });
        }
        function ngayNhap(v) {
            if (typeof v === "number" && v > 20000 && v < 80000) { var d = new Date(Date.UTC(1899, 11, 30) + Math.round(v) * 864e5); return d.getUTCFullYear() + "-" + ("0" + (d.getUTCMonth() + 1)).slice(-2) + "-" + ("0" + d.getUTCDate()).slice(-2); }
            var m2 = /^(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{4})$/.exec($.trim(v || "")); if (m2) return m2[3] + "-" + ("0" + m2[2]).slice(-2) + "-" + ("0" + m2[1]).slice(-2);
            return /^\d{4}-\d{2}-\d{2}/.test(String(v || "")) ? String(v).slice(0, 10) : "";
        }
        function phanTich(hang) {
            var dau = -1, cot = {}, KEY = { ma: /^ma( hs| ho so)?$/, ten: /^ten( ho so)?/, loai: /^loai/, so: /^so (van ban|vb)/, ngay: /^ngay (van ban|vb)/, nguoi: /^nguoi thuc hien/, han: /^han/, tt: /^trang thai/, gc: /^ghi chu/ };
            for (var r = 0; r < Math.min(hang.length, 15) && dau < 0; r++) {
                var tim = {}; (hang[r] || []).forEach(function (g, c) { var t = chuan($.trim(g)); Object.keys(KEY).forEach(function (k) { if (tim[k] == null && KEY[k].test(t)) tim[k] = c; }); });
                if (tim.ma != null || tim.ten != null) { dau = r; cot = tim; }
            }
            if (dau < 0) throw new Error("Không thấy dòng tiêu đề có cột «Mã HS» hoặc «Tên hồ sơ».");
            var theoMa = {}, theoTen = {}, kq = [], khong = [], TTT = { "hoan thanh": "HT", "hoan thien": "HT", "dang thuc hien": "DTH", "can bo sung": "CBS", "cho duyet": "CD" };
            ds.forEach(function (x) { theoMa[x.ma.toLowerCase()] = x; theoTen[chuan(x.ten).trim()] = x; });
            hang.slice(dau + 1).forEach(function (h, i) {
                h = h || []; var g = function (k) { return cot[k] == null ? "" : h[cot[k]]; };
                var x = theoMa[String(g("ma") || "").trim().toLowerCase()] || theoTen[chuan(g("ten")).trim()];
                if (!$.trim(g("ma")) && !$.trim(g("ten"))) return;
                if (!x) { khong.push("Dòng " + (dau + i + 2) + ": " + (g("ma") || g("ten"))); return; }
                var v = { KhoaMuc: x.khoa, TenMuc: x.ten }, tr = [];
                if (cot.loai != null) { v.LoaiHoSo = $.trim(g("loai")); tr.push("LoaiHoSo"); }
                if (cot.so != null) { v.SoVanBan = $.trim(g("so")); tr.push("SoVanBan"); }
                if (cot.ngay != null) { v.NgayVanBan = ngayNhap(g("ngay")); tr.push("NgayVanBan"); }
                if (cot.han != null) { v.HanHoanThanh = ngayNhap(g("han")); tr.push("HanHoanThanh"); }
                if (cot.gc != null) { v.GhiChu = $.trim(g("gc")); tr.push("GhiChu"); }
                if (cot.tt != null) { var t = chuan($.trim(g("tt"))); if (TTT[t]) { v.TrangThai = TTT[t]; tr.push("TrangThai"); } else if (t && t !== "qua han") khong.push(x.ma + ": trạng thái «" + g("tt") + "» không nhận"); }
                if (cot.nguoi != null) {
                    var tn = chuan($.trim(g("nguoi"))), n = !tn ? null : ng.filter(function (p) { return chuan(p.UserName) === tn || chuan(p.HoTen) === tn; });
                    if (!tn) { v.NguoiThucHienId = ""; tr.push("NguoiThucHienId"); } else if (n.length === 1) { v.NguoiThucHienId = n[0].Id; tr.push("NguoiThucHienId"); } else khong.push(x.ma + ": " + (n.length ? "nhiều người tên" : "không thấy người") + " «" + g("nguoi") + "»");
                }
                v._tr = tr; kq.push(v);
            });
            return { dong: kq, khong: khong };
        }
        function importExcel() {
            var m = cuaSo("Import hồ sơ bằng Excel", "file-import"); m.$m.addClass("dax-hscs");
            m.$t.html("<p style='margin:0'>Chọn tệp .xlsx có dòng tiêu đề: <b>Mã HS</b> hoặc <b>Tên hồ sơ</b> (để khớp giấy tờ), và các cột cần cập nhật: Loại hồ sơ · Số văn bản · Ngày văn bản · Người thực hiện (họ tên hoặc tài khoản) · Hạn hoàn thành · Trạng thái · Ghi chú. Cột nào không có thì giữ nguyên. Mẹo: bấm «Xuất Excel» để lấy đúng mẫu.</p>" +
                "<input type='file' accept='.xlsx,.xlsm' data-tep style='min-height:41px'><div data-kq></div>");
            var ket = null;
            m.$c.html("<button type='button' class='btn btn-light border' data-huy>Huỷ</button><button type='button' class='btn btn-primary' data-luu disabled><i class='fas fa-save mr-1' aria-hidden='true'></i>Cập nhật</button>");
            m.$c.find("[data-huy]").on("click", m.dong);
            m.$t.find("[data-tep]").on("change", function () {
                var f = this.files && this.files[0]; if (!f) return; m.$t.find("[data-kq]").html(DANG("Đang đọc tệp…"));
                docXlsx(f).then(function (h) {
                    ket = phanTich(h);
                    m.$t.find("[data-kq]").html("<div class='dax-bcdang' style='margin:8px 0 0'><i class='fas fa-check-circle' aria-hidden='true'></i>Khớp <b>" + ket.dong.length + "</b> hồ sơ" + (ket.khong.length ? " · <b>" + ket.khong.length + "</b> dòng bỏ qua" : "") + ".</div>" +
                        (ket.khong.length ? "<ul class='dax-ttin' style='max-height:180px;overflow:auto'>" + ket.khong.slice(0, 100).map(function (t) { return "<li class='dax-qh'>" + E(t) + "</li>"; }).join("") + "</ul>" : ""));
                    m.$c.find("[data-luu]").prop("disabled", !ket.dong.length);
                }).catch(function (e) { ket = null; m.$t.find("[data-kq]").html(TRONG((e && e.message) || String(e), "exclamation-circle")); m.$c.find("[data-luu]").prop("disabled", true); });
            });
            m.$c.find("[data-luu]").on("click", function () {
                if (!ket || !ket.dong.length) return; var $b = $(this).prop("disabled", true), nhom = {};
                ket.dong.forEach(function (v) { var k = v._tr.join(","); (nhom[k] = nhom[k] || []).push(v); delete v._tr; });
                var ks = Object.keys(nhom).filter(Boolean), chay = function (i) { return i >= ks.length ? $.Deferred().resolve().promise() : hstd("hstd-ghi", "LUU", { DuAnId: o.duAnId, Truong: ks[i], ThaoTac: "Import Excel", Dong: nhom[ks[i]] }).then(function () { return chay(i + 1); }); };
                chay(0).done(function () { bao("Đã import " + ket.dong.length + " hồ sơ.", "ok"); m.dong(); napTd().then(ve); }).fail(function (e) { bao(e); $b.prop("disabled", false); });
            });
        }
        /* 07/12: khối lượng lưu trữ đã chuyển sang «Khối lượng thi công dự án» (SBDaXem.khoiLuong — nhóm Chấm công – Sản lượng dự án) */
        var hen = null;
        $el.off(".daxhs").on("click.daxhs", "tr[data-dax-hs]", function (e) { if ($(e.target).closest("button,a,input").length) return; st.chon = +this.getAttribute("data-dax-hs"); ve(); })
            .on("keydown.daxhs", "tr[data-dax-hs]", function (e) { if (e.key === "Enter" && !$(e.target).is("input")) { st.chon = +this.getAttribute("data-dax-hs"); ve(); } })
            .on("click.daxhs", "[data-dax-xemhs]", function () { var x = loc()[+this.getAttribute("data-dax-xemhs")]; if (x && window.sbXemTepDs) window.sbXemTepDs(tepDs(x), 0, { nguon: "Hồ sơ dự án" }); })
            .on("click.daxhs", "[data-dax-chiase]", function () { var x = loc()[+this.getAttribute("data-dax-chiase")]; if (x && window.sbChiaSeTep) { try { window.sbChiaSeTep(x.tep.map(function (f) { return { Id: f.Id, Nguon: "HOSO", Ten: f.TenFile, MoRong: f.TenMoRong, Url: f.Url }; })); } catch (e) { } } })
            .on("click.daxhs", "[data-dax-suahs]", function () { var x = loc()[+this.getAttribute("data-dax-suahs")]; if (x) suaMot(x); })
            .on("change.daxhs", "[data-dax-tick]", function () { var k = this.getAttribute("data-dax-tick"); if (this.checked) st.tick[k] = 1; else delete st.tick[k]; ve(); })
            .on("change.daxhs", "[data-dax-tickall]", function () { var c = this.checked; loc().forEach(function (x) { if (c) st.tick[x.khoa] = 1; else delete st.tick[x.khoa]; }); ve(); })
            .on("click.daxhs", "[data-dax-hl]", function () { hangLoat(this.getAttribute("data-dax-hl")); })
            .on("click.daxhs", "[data-dax-ls]", lichSu)
            .on("click.daxhs", "[data-dax-import]", importExcel)
            .on("click.daxhs", "[data-dax-trang]", function () { st.trang = +this.getAttribute("data-dax-trang"); ve(); })
            .on("change.daxhs", "[data-dax-sel]", function () { st[this.getAttribute("data-dax-sel")] = this.value; st.chon = 0; st.trang = 1; ve(); })
            .on("input.daxhs", "[data-dax-tim]", function () { st.tim = this.value; st.chon = 0; st.trang = 1; clearTimeout(hen); hen = setTimeout(ve, 250); })
            .on("click.daxhs", "[data-dax-theobo]", theoBo)
            .on("click.daxhs", "[data-dax-ds]", function () { tabHoSo($el, o, bo); })
            .on("click.daxhs", "[data-dax-xuat]", function () {
                if (!window.sbXuatSo) return; var c = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 120 }; };
                window.sbXuatSo([{ Ten: "Hồ sơ dự án", Cot: [c("STT", "so", 50), c("Mã HS"), c("Tên hồ sơ", "chu", 320), c("Giai đoạn", "chu", 200), c("Loại hồ sơ", "chu", 150), c("Số văn bản"), c("Ngày văn bản"), c("Người thực hiện", "chu", 180), c("Hạn hoàn thành"), c("Số tệp", "so", 70), c("Trạng thái"), c("Ghi chú", "chu", 220), c("Tệp", "chu", 380)],
                    Dong: loc().map(function (x, i) { return { O: [i + 1, x.ma, x.ten, x.gd, x.td.LoaiHoSo || "", x.td.SoVanBan || "", dd(x.td.NgayVanBan), x.td.NguoiThucHien || "", dd(x.td.HanHoanThanh), x.tep.length, TT_HS[ttCua(x)][0], x.td.GhiChu || "", x.tep.map(function (f) { return f.TenFile + (f.TenMoRong || ""); }).join("; ")] }; }) }], "HoSo_" + String(o.ma || "DuAn").replace(/[^\w.-]+/g, "_"), o.ten || "Hồ sơ dự án");
            });
    }

    /* ================= TAB BÁO CÁO & THỐNG KÊ (06/12/2026 — mẫu «Báo cáo dự án» của chủ dự án) =================
       Một nguồn với «Báo cáo tiến độ tuần» (Tiến độ dự án): bảng DUAN_BAOCAO_TIENDO + sp_DUAN_BaoCaoTienDo (mở rộng: Loai, DanhGia, KeHoachTiep,
       KhoiLuong JSON, nháp/đã gửi, đã xem — DOCUMENTS/DuAn/baocao_duan_morong_06-12.sql), cầu nối /TienDoDuAn/BctdApi (quyền Tiến độ dự án).
       Khối lượng theo dòng kế hoạch chi phí (dòng «đầu ra», chưa có thì mọi dòng) + hạng mục tự thêm; lũy kế = tổng «kỳ này» các báo cáo ĐÃ GỬI trước kỳ.
       Kiến nghị / phát sinh = HT_HOATDONG Loai VIEC (người xử lý + hạn → hiện ở «Hoạt động của tôi» người được giao), ý kiến chỉ đạo = GHICHU,
       RefType 'DUAN_BAOCAO', RefId = dự án (/Home/HdApi sẵn có). Tệp minh chứng: KT_DINHKEM RefType 'BCTD' (/TienDoDuAn/BctdDinhKem). */
    var LOAI_BC = { NGAY: ["Báo cáo ngày", "calendar-day"], TUAN: ["Báo cáo tuần", "calendar-week"], DOTXUAT: ["Đột xuất", "bolt"] };
    var DGIA = { DUNG: ["Đúng tiến độ", "ok"], CHAM: ["Chậm tiến độ", "warn"], RUIRO: ["Có rủi ro", "bad"] };
    var MUC = { KC: ["Khẩn cấp", "bad", "exclamation-circle"], UT: ["Ưu tiên cao", "warn", "arrow-up"], BT: ["Bình thường", "info", "info-circle"] };
    function bctd(thaoTac, obj) {
        return $.ajax({ url: "/TienDoDuAn/BctdApi/" + (["DS", "XEM", "KLCC", "LS"].indexOf(thaoTac) >= 0 ? "bctd" : "bctd-ghi"), type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
            data: JSON.stringify({ ThaoTac: thaoTac, Json: JSON.stringify(obj || {}) }) })
            .then(function (r) { if (!r || r.IsSuccess === false) return $.Deferred().reject((r && r.Message) || "Không đọc được báo cáo dự án.").promise(); var d = r.Data || {}; return d.B || d.b || []; },
                function (x) { return $.Deferred().reject(x && x.status === 403 ? "Bạn chưa có quyền «Tiến độ dự án» để xem / lập báo cáo dự án." : "Không kết nối được máy chủ.").promise(); });
    }
    function hdApi(id, body) {
        return $.ajax({ url: "/Home/HdApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(body || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess !== false ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi gọi máy chủ.").promise(); },
                function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }
    function BoBC(o) {
        var c = {};
        function nho(k, f) { return c[k] || (c[k] = f().then(null, function (e) { delete c[k]; return $.Deferred().reject(e).promise(); })); }
        return {
            ds: function () { return nho("ds", function () { return bctd("DS", { DuAnId: o.duAnId }); }); },
            hd: function () { return nho("hd", function () { return hdApi("danh-sach", { RefType: "DUAN_BAOCAO", RefId: o.duAnId }); }); },
            nguoi: function () { return nho("ng", function () { return hdApi("nguoi-dung", {}); }); },
            xoa: function (k) { if (k) delete c[k]; else c = {}; }
        };
    }
    function mucCua(td) {
        var m = /^\[(Khẩn cấp|Ưu tiên cao|Bình thường)\]\s*/.exec(td || "");
        return { k: !m ? "BT" : m[1] === "Khẩn cấp" ? "KC" : m[1] === "Ưu tiên cao" ? "UT" : "BT", ten: m ? String(td).slice(m[0].length) : (td || "") };
    }
    function kyCua(loai, d) { d = d || homNay(); if (loai === "TUAN") { var a = dauTuan(d), b = new Date(a); b.setDate(b.getDate() + 6); return [a, b]; } return [d, d]; }
    function tenKy(b) {
        var tu = ngayD(b.TuNgay), den = ngayD(b.DenNgay) || ngayD(b.NgayTao) || tu, l = b.Loai || "TUAN";
        if (l === "TUAN" && tu) return "Tuần " + tuanSo(tu) + " · " + dm(tu) + " – " + dd(den);
        return (l === "NGAY" ? "Ngày " : "Đột xuất ") + dd(den || tu);
    }
    function docKL(b) { if (!b || !b.KhoiLuong) return []; if (Array.isArray(b.KhoiLuong)) return b.KhoiLuong; try { return JSON.parse(b.KhoiLuong) || []; } catch (e) { return []; } }
    function cung(a, b) { return String(a || "").toLowerCase() === String(b || "").toLowerCase(); }
    function ttKN(x) { return x.TrangThai === 2 ? ["Đã xử lý", "ok"] : x.TrangThai === 3 ? ["Đã huỷ", ""] : x.QuaHan ? ["Quá hạn", "bad"] : ["Chờ xử lý", "warn"]; }
    function bao(m, loai) { var f = loai === "ok" ? window.showSuccessNotify : window.showErrorNotify; if (f) f(m); else alert(m); }
    var daCssBc = false;
    function cssBc() {
        if (daCssBc) return; daCssBc = true;
        $("<style id='sbDaXemBcCss'>").text([
            ".dax-bcthanh{display:flex;flex-wrap:wrap;align-items:center;gap:8px 10px;margin:0 0 12px}",
            ".dax-bcthanh .dax-ky{display:inline-flex;align-items:center;gap:8px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:0 4px 0 12px;min-height:41px;background:var(--bg-card, #fff);font-size:13px;white-space:nowrap}",
            ".dax-bcthanh .dax-ky input{border:0;min-height:39px;max-width:150px;background:transparent}",
            ".dax-bcthanh .dax-nbc{display:inline-flex;align-items:center;gap:8px;min-height:41px;border:1px solid rgba(0,0,0,.08);border-radius:var(--sb-bo-o,8px);padding:0 12px;font-size:13px;background:var(--bg-card, #fff);white-space:nowrap}",
            ".dax-bcthanh .dax-nbc i,.dax-bcthanh .dax-ky>i{color:var(--primary-color)}",
            ".dax-bcdang{display:flex;flex-wrap:wrap;align-items:center;gap:8px;background:var(--color-info-bg,#e7f3fb);color:var(--color-info-text,#145a7a);border-radius:var(--sb-bo-o,8px);padding:6px 6px 6px 12px;margin:0 0 12px;font-size:13px}",
            ".dax-bcdang .btn{min-height:36px;margin-left:auto}",
            ".dax-bcluoi{display:grid;grid-template-columns:minmax(0,1fr) 320px;gap:12px;align-items:start}",
            "@media (max-width:1499.98px){.dax-bcluoi{grid-template-columns:minmax(0,1fr) 280px}.dax-bang input.dax-kyn{width:92px}}","@media (max-width:1199.98px){.dax-bcluoi{grid-template-columns:minmax(0,1fr)}}",".dax-bcluoi>*{min-width:0}",
            "@media (max-width:767.98px){.dax-bcthanh .dax-ky,.dax-bcthanh .dax-nbc{flex:1 1 100%;white-space:normal;flex-wrap:wrap;min-width:0}.dax-bcthanh .dax-ky input{max-width:none;flex:1 1 140px;min-width:0}.dax-bcdang .btn{margin-left:0}}",
            ".dax-bang input.dax-kyn{width:110px;min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:4px 8px;text-align:right;font-size:13.5px;background:var(--bg-card, #fff)}",
            ".dax-bang input.dax-kyn:focus{border-color:var(--primary-color);outline:0;box-shadow:0 0 0 2px var(--primary-color-soft,#eef3f9)}",
            ".dax-tyle{display:inline-block;min-width:58px;text-align:right}",
            ".dax-dg{display:flex;flex-wrap:wrap;align-items:center;gap:8px 10px;padding:10px 12px 0}.dax-dg>b{font-size:13px;margin-right:4px}",
            ".dax-dg label{display:inline-flex;align-items:center;gap:8px;min-height:41px;margin:0;padding:0 12px;border:1px solid var(--border-color-second, #ced4da);border-radius:999px;cursor:pointer;background:var(--bg-card, #fff);font-size:13.5px}",
            ".dax-dg label.is-chon{border-color:var(--primary-color);box-shadow:0 0 0 2px var(--primary-color-soft,#eef3f9);font-weight:600}",
            ".dax-ba{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px;padding:10px 12px 12px}@media (max-width:991.98px){.dax-ba{grid-template-columns:1fr}}",
            ".dax-ba label{display:flex;align-items:center;gap:8px;font-size:13.5px;font-weight:700;margin:0 0 6px}.dax-ba label i{color:var(--primary-color)}.dax-ba label em{color:var(--color-danger,#d9534f);font-style:normal}",
            ".dax-ba textarea{width:100%;min-height:118px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:8px 10px;font-size:13.5px;resize:vertical;background:var(--bg-card, #fff)}",
            ".dax-ba textarea[readonly],.dax-bang input.dax-kyn[readonly]{background:var(--primary-color-soft,#eef3f9)}",
            ".dax-bccuoi{display:flex;flex-wrap:wrap;align-items:center;gap:10px;margin:0 0 12px}.dax-bccuoi .btn{min-height:41px;min-width:max-content;padding:0 18px}",
            ".dax-bccuoi .dax-bcghi{margin-left:auto;display:flex;gap:10px;flex-wrap:wrap}",
            ".dax-bctep{display:inline-flex;align-items:center;gap:8px;min-height:41px;border:1px dashed var(--primary-color);color:var(--primary-color);background:var(--bg-card, #fff);border-radius:var(--sb-bo-o,8px);padding:0 14px;font-size:13.5px}",
            ".dax-ls{list-style:none;margin:0;padding:6px 12px 10px}.dax-ls li{position:relative;display:flex;gap:10px;align-items:flex-start;padding:8px 0 8px 18px;cursor:pointer;border-radius:8px}",
            ".dax-ls li:before{content:'';position:absolute;left:4px;top:0;bottom:0;border-left:2px solid var(--primary-color-soft,#dbe6f3)}.dax-ls li:after{content:'';position:absolute;left:0;top:15px;width:10px;height:10px;border-radius:50%;background:var(--primary-color)}",
            ".dax-ls li:hover,.dax-ls li.is-chon{background:var(--primary-color-soft,#eef3f9)}.dax-ls li>div{flex:1 1 auto;min-width:0}.dax-ls li b{display:block;font-size:13.5px}.dax-ls li small{color:var(--text-muted, #6c757d);font-size:12.5px}",
            ".dax-gap{margin:10px 12px 12px;border:1px solid var(--color-danger,#d9534f);background:var(--color-danger-bg,#fdeaea);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;cursor:pointer}",
            ".dax-gap+.dax-gap{margin-top:0}.dax-gap b{display:flex;gap:8px;align-items:center;font-size:13.5px}.dax-gap b .dax-chip{margin-left:auto}.dax-gap p{margin:4px 0;font-size:13px}",
            ".dax-gap small{display:flex;flex-wrap:wrap;gap:4px 14px;color:var(--color-label, #495057);font-size:12.5px}.dax-gap small .is-xau{color:var(--color-danger,#d9534f);font-weight:600}",
            ".dax-yk{padding:10px 12px 12px}.dax-yk textarea{width:100%;min-height:82px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:8px 10px;font-size:13.5px;resize:vertical}",
            ".dax-yk .btn{min-height:41px;margin-top:8px;float:right;min-width:max-content}.dax-yk:after{content:'';display:block;clear:both}",
            ".dax-yk ul{list-style:none;margin:0 0 10px;padding:0}.dax-yk li{border-left:3px solid var(--primary-color);background:var(--primary-color-soft,#eef3f9);border-radius:0 8px 8px 0;padding:6px 10px;margin-bottom:8px;font-size:13px;white-space:pre-wrap;word-break:break-word}",
            ".dax-yk li small{display:block;color:var(--text-muted, #6c757d);font-size:12px;white-space:normal}",
            ".dax-tkkpi{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin:0 0 12px}@media (max-width:991.98px){.dax-tkkpi{grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}}",
            "#baoCaoDuAn .btn-link[data-bc-kn],#baoCaoDuAn .btn-link[data-bc-knxong],#baoCaoDuAn .btn-link[data-bc-knxoa]{min-width:40px;min-height:40px;padding:0 8px}",
            ".dax-klo{display:flex;align-items:center;justify-content:flex-end;gap:2px}.dax-klo>span{display:inline-flex;align-items:center;min-width:22px}.dax-klo .btn-link{display:inline-flex!important;align-items:center;justify-content:center;min-width:40px!important;min-height:40px!important;height:40px;padding:0 6px!important;line-height:1}",
            ".dax-bang input.dax-kyn.is-tay{border-color:var(--color-warning,#e0a100);background:var(--color-warning-bg,#fff8e6)}.dax-mk-cc{color:var(--color-success,#2e9d5b);margin-left:6px}.dax-mk-tay{color:var(--color-warning,#e0a100);margin-left:6px}",
            "#baoCaoDuAn .dax-ghep{display:inline-flex!important;align-items:center;gap:5px;min-height:40px!important;height:auto!important;line-height:1.2!important;text-decoration:none!important;padding:0 6px!important;font-size:12.5px;font-weight:600;color:var(--primary-color)!important;vertical-align:middle;white-space:nowrap}#baoCaoDuAn .dax-ghep.is-bo{color:var(--color-success,#2e9d5b)!important;font-weight:500;max-width:100%}.dax-ghep.is-bo span{overflow:hidden;text-overflow:ellipsis;max-width:160px}.dax-ghepx{color:var(--text-muted, #6c757d);margin-left:2px}#baoCaoDuAn .dax-ghep.is-bo:hover .dax-ghepx{color:var(--color-danger,#d9534f)}.dax-ghepghi{font-size:13px;color:var(--color-label, #495057);margin:0 0 10px}.dax-ghepds{display:flex;flex-direction:column;gap:6px;margin-top:10px;max-height:55vh;overflow:auto}.dax-ghepdong{display:flex;gap:10px;align-items:flex-start;padding:10px 12px;border:1px solid rgba(0,0,0,.1);border-radius:var(--sb-bo-o,8px);margin:0;cursor:pointer;min-height:44px}.dax-ghepdong.is-on{border-color:var(--primary-color);background:var(--primary-color-soft,#eef3ff)}.dax-ghepdong input{margin-top:3px;flex:none}.dax-ghepdong span{display:flex;flex-direction:column;min-width:0}.dax-ghepdong small{color:var(--text-muted, #6c757d)}.dax-ghepcb{color:var(--color-warning,#b07d00)!important}" +
            ".dax-bang td.dax-tdky{min-width:150px;white-space:normal;word-break:keep-all;overflow-wrap:normal}.dax-cot u.dax-cotkl,.dax-cotchu i.dax-cotkl{background:var(--primary-color)!important;opacity:.55}.dax-cotchu{display:flex;flex-wrap:wrap;gap:6px 16px;padding:0 12px 10px;font-size:12px;color:var(--text-muted, #6c757d)}.dax-cotchu span{display:inline-flex;align-items:center;gap:6px}.dax-cotchu i{display:inline-block;width:12px;height:12px;border-radius:3px}.dax-bang td.dax-kltay{color:var(--color-warning-ink,#a86b00);background:var(--color-warning-bg,#fff8e6)}.dax-bang td.dax-kltay i{font-size:10px;margin-left:3px}" +
            ".dax-ccghi{padding:6px 12px 8px;font-size:12.5px;color:var(--color-label, #495057);border-bottom:1px solid rgba(0,0,0,.06)}.dax-chuakh{display:inline-flex;align-items:center;gap:4px;color:var(--color-warning-text,#8a5a00);font-size:12px;font-weight:600;white-space:nowrap;cursor:help}.dax-chuakh-ghi{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:8px;border-top:1px solid rgba(0,0,0,.06);border-bottom:0;padding:8px 12px}#baoCaoDuAn .dax-chuakh-ghi .btn{min-height:41px;min-width:max-content;font-size:14px!important;font-weight:600;padding:0 14px!important;margin:0!important;display:inline-flex;align-items:center}"+
            ".dax-ccnut{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end}.dax-ccnut .btn{min-height:41px;min-width:max-content;display:inline-flex;align-items:center;justify-content:center;gap:6px;font-size:14px;font-weight:600;padding:0 14px;margin:0!important;white-space:nowrap}.dax-ccnut .btn i{margin:0!important}@media (max-width:767.98px){.dax-hop>.dax-dau>h3{flex:1 0 100%;min-width:0}.dax-ccnut{display:flex;flex-wrap:wrap;width:100%;gap:8px}#baoCaoDuAn .dax-ccnut .btn{flex:1 1 max-content;min-width:max-content!important;padding:0 12px!important;font-size:14px!important;gap:6px}.dax-ccghi{padding:8px 10px}}",
            ".dax-hn{padding:10px 12px}.dax-hn>div{display:grid;grid-template-columns:minmax(90px,38%) minmax(0,1fr) 64px;gap:10px;align-items:center;font-size:13px;padding:5px 0}",
            ".dax-hn>div span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.dax-hn>div i{display:block;height:14px;border-radius:999px;background:rgba(0,0,0,.07);overflow:hidden}.dax-hn>div i u{display:block;height:100%;background:var(--primary-color)}",
            ".dax-hn>div i u.is-ok{background:var(--color-success,#2e9d5b)}.dax-hn>div i u.is-warn{background:var(--color-warning,#e0a100)}.dax-hn>div i u.is-bad{background:var(--color-danger,#d9534f)}.dax-hn>div b{text-align:right}",
            "@media (max-width:767.98px){.dax-bcthanh>*{flex:1 1 auto}.dax-bcthanh .dax-gat{width:100%}.dax-bcthanh .dax-gat button{flex:1 1 0}.dax-bccuoi .dax-bcghi{width:100%;margin-left:0}.dax-bccuoi .dax-bcghi .btn{flex:1 1 calc(50% - 5px);min-width:max-content;margin:0!important}.dax-bccuoi .dax-bcghi [data-bc-luu='1']{flex-basis:100%}}"
        ].join("")).appendTo("head");
    }

    function tabBaoCao($el, o, bo) {
        cssBc();
        var B = o.bc, st = { che: "bc", loai: "TUAN", ds: [], hd: [], kh: null, cur: null, kl: {}, hetLs: false, hetYk: false, them: [], ng: {}, ccKey: null, ccMap: null, ccThem: [], ccTT: "", ccLech: 0 };
        $el.html(DANG("Đang đọc báo cáo dự án…"));
        setTimeout(function () { tai(); }, 0);
        function tai(giuId) {
            $.when(B.ds(), B.hd().then(null, function () { return $.Deferred().resolve([]); }), bo.kh().then(null, function () { return $.Deferred().resolve(null); }))
                .done(function (d, hd, kh) {
                    st.ds = d[0] || []; st.da = (d[1] || [])[0] || null; st.hd = hd || []; st.kh = kh;
                    var giu = giuId && st.ds.filter(function (b) { return cung(b.Id, giuId); })[0];
                    giu ? moBC(giu, true) : chonKy(kyCua(st.loai));
                    ve(); o.capNhatKpiBc && o.capNhatKpiBc(st.hd);
                }).fail(function (t) { $el.html(TRONG(t, "exclamation-circle")); nhungKl($el); });   // 07/12: vẫn hiện khối lượng thi công nếu được xem
        }
        /* 07/12: khối «Khối lượng thi công dự án» (+ tài liệu lưu trữ khi có địa bàn) cuối phần Thống kê — dùng cả khi không đọc được báo cáo
           (người được giao quản lý dự án chưa có quyền Tiến độ dự án vẫn xem được khối lượng). */
        function nhungKl($el) {
            var h = "";
            h += "<section class='dax-hop d-none' data-kltc-khung='cv'><div class='dax-dau'><h3><i class='fas fa-layer-group' aria-hidden='true'></i>Khối lượng thi công dự án</h3></div><div style='padding:10px 12px' data-kltc='cv'></div></section>" +
                "<section class='dax-hop d-none' data-kltc-khung='tl'><div class='dax-dau'><h3><i class='fas fa-archive' aria-hidden='true'></i>Tài liệu lưu trữ – số hoá theo địa bàn</h3></div><div style='padding:10px 12px' data-kltc='tl'></div></section>";
            $el.append(h);
            // 07/12: người được giao quản lý dự án này (chủ trì / quyền phân công / quản lý chấm công) mặc định được xem — ?duAnId= để máy chủ xét theo dự án
            $.ajax({ url: "/TheoDoiDuAn/HstdQuyen", data: { duAnId: o.duAnId || "" }, cache: true, global: false, dataType: "json" }).done(function (q) {
                if (!(q && q.Data && q.Data.Xem)) return;   // không có quyền xem, không được giao quản lý → không hiện
                $el.find("[data-kltc-khung='cv']").removeClass("d-none");
                var moTl = function (nhap) { return khoiLuong({ el: $el.find("[data-kltc='tl']"), mau: "tl", duAnId: o.duAnId, ten: o.ten || "", ma: o.ma || "", moNhap: !!nhap }); };
                khoiLuong({ el: $el.find("[data-kltc='cv']"), mau: "cv", duAnId: o.duAnId, ten: o.ten || "", ma: o.ma || "",
                    moDiaBan: function () { moTl(true); var k = $el.find("[data-kltc-khung='tl']")[0]; if (k) setTimeout(function () { k.scrollIntoView({ block: "start", behavior: "smooth" }); }, 400); } });
                moTl(false);
            });
        }
        function cuaToi(b) { return cung(b.NguoiTao, o.user); }
        function chonKy(ky) {
            var tu = iso(ky[0]), den = iso(ky[1]);
            var b = st.ds.filter(function (x) { return cuaToi(x) && (x.Loai || "TUAN") === st.loai && String(x.TuNgay || "").slice(0, 10) === tu && String(x.DenNgay || "").slice(0, 10) === den; })[0];
            if (b && st.loai !== "DOTXUAT") return moBC(b, true);
            st.cur = { Loai: st.loai, TuNgay: tu, DenNgay: den, DanhGia: "DUNG", NoiDung: "", KhoKhan: "", KeHoachTiep: "", TrangThai: 0, CoSua: true, moi: true };
            st.kl = {}; st.them = []; st.ng = {}; st.ccKey = null;
        }
        function moBC(b, khongXem) {
            st.cur = $.extend({}, b); st.loai = b.Loai || "TUAN"; st.kl = {}; st.them = [];
            st.ng = {}; st.ccKey = null;
            docKL(b).forEach(function (x) { var k = String(x.Id).toLowerCase(); st.kl[k] = N(x.Ky); st.ng[k] = { Nguon: x.Nguon || null, TuDong: x.TuDong != null ? N(x.TuDong) : null }; });
            if (!khongXem && b.TrangThai === 1 && !b.NgayXem && !cuaToi(b))   // người khác mở báo cáo đã gửi → «Đã xem»
                bctd("XEM", { Id: b.Id }).done(function () { b.NgayXem = new Date(); b.NguoiXem = o.user; B.xoa("ds"); veLs(); });
        }
        /* 06/12 khuya — «In báo cáo»: bản A4 dọc của báo cáo đang xem/sửa (số đang nhập trên màn, chưa cần lưu) — gửi lãnh đạo / chủ đầu tư, «Lưu thành PDF» trên hộp in */
        function inBC() {
            var c = st.cur; if (!c) return;
            var f = {}; $el.find("[data-bc-f]").each(function () { f[this.getAttribute("data-bc-f")] = this.value; });
            var dgv = $el.find(".dax-dg input:checked").val() || c.DanhGia || "DUNG", hm = hangMuc();
            var tu = ngayD(c.TuNgay), den = ngayD(c.DenNgay) || tu, denCuoi = den ? new Date(den.getFullYear(), den.getMonth(), den.getDate(), 23, 59, 59) : null;
            var kn = st.hd.filter(function (x) { if (x.Loai !== "VIEC") return false; var t = ngayD(x.NgayTao); return x.TrangThai === 1 || (t && (!tu || t >= tu) && (!denCuoi || t <= denCuoi)); });
            var yk = st.hd.filter(function (x) { var t = ngayD(x.NgayTao); return x.Loai === "GHICHU" && t && (!tu || t >= tu) && (!denCuoi || t <= denCuoi); });
            function dong(t) { return E(t || "").replace(/\n/g, "<br>") || "<i>(không có)</i>"; }
            var tieu = (LOAI_BC[c.Loai || "TUAN"] || LOAI_BC.TUAN)[0].toUpperCase() + " DỰ ÁN", trang = c.TrangThai === 1 ? "Đã gửi " + dd(c.NgaySua || c.NgayTao) : c.moi ? "Chưa lưu" : "Bản nháp";
            var h = "<div class='dau'><div><b>" + E(o.ma || "") + "</b>" + (o.ma ? " · " : "") + E(o.ten || "") + "</div><div class='phai'>" + E(trang) + "</div></div>" +
                "<h1>" + E(tieu) + "</h1><p class='ky'>Kỳ báo cáo: " + E(tenKy(c)) + " · Người báo cáo: " + E(c.moi ? (o.hoTen || o.user || "") : (c.NguoiBaoCao || c.NguoiTao || "")) + "</p>" +
                "<h2>1. Khối lượng thực hiện</h2>" + (hm.length ? "<table><thead><tr><th>#</th><th>Hạng mục công việc</th><th>ĐVT</th><th>KL kế hoạch</th><th>Lũy kế kỳ trước</th><th>Kỳ này</th><th>Lũy kế</th><th>Tỷ lệ</th></tr></thead><tbody>" +
                    hm.map(function (x, i) { var k = String(x.Id).toLowerCase(), tr = luyTruoc(x.Id), ky = N(st.kl[k]), lk = tr + ky; return "<tr><td class='g'>" + (i + 1) + "</td><td>" + E(x.Ten) + "</td><td class='g'>" + E(x.DVT) + "</td><td class='s'>" + (x.KH ? nKL(x.KH) : "—") + "</td><td class='s'>" + nKL(tr) + "</td><td class='s'><b>" + (ky ? nKL(ky) : "") + "</b></td><td class='s'>" + nKL(lk) + "</td><td class='s'>" + (x.KH ? pt(lk * 100 / x.KH, 1) : "—") + "</td></tr>"; }).join("") +
                    "</tbody></table>" : "<p><i>(chưa có hạng mục)</i></p>") +
                "<h2>2. Báo cáo nhanh</h2><p><b>Đánh giá tiến độ:</b> " + E((DGIA[dgv] || DGIA.DUNG)[0]) + " · <b>Tiến độ ước tính:</b> " + pt(tienDoChung(hm), 0) + "</p>" +
                "<p class='m'>Kết quả thực hiện trong kỳ</p><div class='o'>" + dong(f.NoiDung != null ? f.NoiDung : c.NoiDung) + "</div>" +
                "<p class='m'>Khó khăn, vướng mắc</p><div class='o'>" + dong(f.KhoKhan != null ? f.KhoKhan : c.KhoKhan) + "</div>" +
                "<p class='m'>Kế hoạch kỳ tới</p><div class='o'>" + dong(f.KeHoachTiep != null ? f.KeHoachTiep : c.KeHoachTiep) + "</div>" +
                "<h2>3. Phát sinh – Kiến nghị – Đề xuất</h2>" + (kn.length ? "<table><thead><tr><th>#</th><th>Nội dung</th><th>Mức độ</th><th>Đề xuất</th><th>Người xử lý</th><th>Hạn</th><th>Trạng thái</th></tr></thead><tbody>" +
                    kn.map(function (x, i) { var m = mucCua(x.TieuDe); return "<tr><td class='g'>" + (i + 1) + "</td><td>" + E(m.ten) + "</td><td class='g'>" + MUC[m.k][0] + "</td><td>" + E(x.NoiDung || "") + "</td><td>" + E(x.NguoiDuocGiao || "") + "</td><td class='g'>" + (x.HanXuLy ? dd(x.HanXuLy) : "") + "</td><td class='g'>" + ttKN(x)[0] + "</td></tr>"; }).join("") + "</tbody></table>" : "<p><i>(không có)</i></p>") +
                (yk.length ? "<h2>4. Ý kiến chỉ đạo / phản hồi trong kỳ</h2><ul>" + yk.map(function (x) { return "<li>" + E(x.NoiDung || x.TieuDe) + " <i>— " + E(x.TenNguoiTao || x.NguoiTao || "") + ", " + dd(x.NgayTao) + "</i></li>"; }).join("") + "</ul>" : "") +
                "<table class='ky-ten'><tr><td>Người duyệt</td><td>Người báo cáo</td></tr><tr><td></td><td><i>" + E(dd(new Date())) + "</i></td></tr><tr><td class='tr'></td><td class='tr'>" + E(c.moi ? (o.hoTen || o.user || "") : (c.NguoiBaoCao || c.NguoiTao || "")) + "</td></tr></table>";
            var css = "@page{size:A4 portrait;margin:14mm 12mm}*{box-sizing:border-box}body{font-family:'Times New Roman',serif;font-size:12.5pt;color:#000;margin:0}.dau{display:flex;justify-content:space-between;gap:12px;font-size:11pt;border-bottom:1px solid #000;padding-bottom:4px}.phai{white-space:nowrap}" +
                "h1{text-align:center;font-size:16pt;margin:14px 0 2px}.ky{text-align:center;margin:0 0 10px;font-style:italic}h2{font-size:13pt;margin:14px 0 6px}table{width:100%;border-collapse:collapse;font-size:11pt}th,td{border:1px solid #000;padding:3px 5px;vertical-align:top}th{background:var(--bg-body, #eee)}.g{text-align:center}.s{text-align:right;white-space:nowrap}" +
                "tr{page-break-inside:avoid}.m{font-weight:bold;margin:8px 0 2px}.o{border:1px solid #999;padding:4px 6px;min-height:28px}ul{margin:4px 0 0 18px;padding:0}.ky-ten{margin-top:22px;border:0}.ky-ten td{border:0;text-align:center;font-weight:bold;width:50%}.ky-ten .tr{height:70px;vertical-align:bottom}";
            var $f = $("<iframe title='In báo cáo' style='position:fixed;right:0;bottom:0;width:0;height:0;border:0'></iframe>").appendTo("body"), d = $f[0].contentWindow.document;
            d.open(); d.write("<!doctype html><html><head><meta charset='utf-8'><title>" + E(tieu + " " + (o.ma || "") + " " + tenKy(c)) + "</title><style>" + css + "</style></head><body>" + h + "</body></html>"); d.close();
            setTimeout(function () { try { $f[0].contentWindow.focus(); $f[0].contentWindow.print(); } catch (e) { bao("Không in được: " + e.message); } setTimeout(function () { $f.remove(); }, 60000); }, 350);
        }
        function laKyNay(b) { var k = kyCua(b.Loai || "TUAN"); return cuaToi(b) && (b.Loai || "TUAN") !== "DOTXUAT" && String(b.TuNgay || "").slice(0, 10) === iso(k[0]) && String(b.DenNgay || "").slice(0, 10) === iso(k[1]); }
        function suaDuoc() { return !!(st.cur && (st.cur.moi || st.cur.CoSua)); }
        function hangMuc() {
            var ct = (st.kh && st.kh.KeHoach && st.kh.KeHoach.ChiTiet) || [], dr = ct.filter(function (x) { return x.IsDauRa; }), m = {}, ds = [];
            st.anCP = 0;
            // 06/12 khuya: dòng không «đầu ra» vẫn hiện khi có số chấm công (khớp tên / đã ghép) hoặc đã có khối lượng nhập — không để mất số
            ct.forEach(function (x) {
                var k = String(x.Id).toLowerCase(); if (m[k]) return;
                var coCC = !!((st.ccMap && st.ccMap[k]) || (st.ccLK && st.ccLK[k])), coKL = !!N(st.kl[k]);
                if (dr.length && !x.IsDauRa && !coCC && !coKL) return;
                // 06/12 khuya — dòng chỉ là chi phí (không khối lượng, không chấm công, chưa từng báo khối lượng: tạm ứng công tác, chi khác…) → không đưa vào bảng khối lượng
                if (!(N(x.KhoiLuong) || N(x.SoLuong)) && !coCC && !coKL && !(st.cur && luyTruoc(x.Id))) { st.anCP++; return; }
                m[k] = { Id: x.Id, Ten: x.NoiDungChi, DVT: x.DVT || "", KH: N(x.KhoiLuong) || N(x.SoLuong), Gt: N(x.ThanhTien), dongKH: true }; ds.push(m[k]);
            });
            st.ds.concat([st.cur]).forEach(function (b) { docKL(b).forEach(function (x) { var k = String(x.Id).toLowerCase(); if (!m[k]) { m[k] = { Id: x.Id, Ten: x.Ten, DVT: x.DVT || "", KH: N(x.KH), Gt: 0, tu: true }; ds.push(m[k]); } }); });
            st.them.forEach(function (x) { var k = String(x.Id).toLowerCase(); if (!m[k]) { m[k] = x; ds.push(x); } });
            (st.ccThem || []).forEach(function (x) { var k = String(x.Id).toLowerCase(); if (!m[k]) { m[k] = x; ds.push(x); } else m[k].cc = true; });
            return ds;
        }
        function luyTruoc(id) {
            var tu = ngayD(st.cur.TuNgay), s = 0;
            st.ds.forEach(function (b) {
                if (b.TrangThai === 0 || (st.cur.Id && cung(b.Id, st.cur.Id))) return;
                var den = ngayD(b.DenNgay) || ngayD(b.NgayTao); if (tu && den && den >= tu) return;
                docKL(b).forEach(function (x) { if (cung(x.Id, id)) s += N(x.Ky); });
            });
            return s;
        }
        function tyLe(h) { var lk = luyTruoc(h.Id) + N(st.kl[String(h.Id).toLowerCase()]); return h.KH > 0 ? lk * 100 / h.KH : null; }
        function chipTL(p) { return p == null ? "<span class='dax-chip'>—</span>" : "<span class='dax-chip dax-tyle' data-t='" + (p > 100.05 ? "warn' title='Vượt khối lượng kế hoạch" : p >= 100 ? "ok" : p >= 50 ? "info" : "warn") + "'>" + pt(p, 1) + "</span>"; }
        function tienDoChung(hm) {
            var w = 0, s = 0; hm.forEach(function (h) { var p = tyLe(h); if (p == null) return; var ww = h.Gt || 1; w += ww; s += ww * Math.min(100, p); });
            return w ? s / w : (st.cur.TienDo != null ? N(st.cur.TienDo) : N(o._td));
        }
        function veLs() {
            var $l = $el.find("[data-k='ls']"); if (!$l.length) return;
            var ds = st.ds.slice().sort(function (a, b) { return (ngayD(b.DenNgay) || 0) - (ngayD(a.DenNgay) || 0) || new Date(b.NgayTao) - new Date(a.NgayTao); }), hien = st.hetLs ? ds : ds.slice(0, 5);
            $l.html("<div class='dax-dau'><h3><i class='fas fa-history' aria-hidden='true'></i>Lịch sử báo cáo dự án</h3>" + (ds.length > 5 ? "<button type='button' class='btn btn-link p-0' data-bc-hetls>" + (st.hetLs ? "Thu gọn" : "Xem tất cả (" + ds.length + ")") + "</button>" : "") + "</div>" +
                (hien.length ? "<ul class='dax-ls'>" + hien.map(function (b) {
                    var tu = ngayD(b.TuNgay), den = ngayD(b.DenNgay) || tu, kn = st.hd.filter(function (x) { var t = ngayD(x.NgayTao); return x.Loai === "VIEC" && t && (!tu || t >= tu) && (!den || t <= den); }).length;
                    var chip = b.TrangThai === 0 ? "<span class='dax-chip'>Nháp</span>" : b.NgayXem ? "<span class='dax-chip' data-t='ok' title='" + E("Xem lúc " + dd(b.NgayXem) + (b.NguoiXem ? " · " + b.NguoiXem : "")) + "'>Đã xem</span>" : "<span class='dax-chip' data-t='warn'>Chờ xem</span>";
                    return "<li data-bc-id='" + E(b.Id) + "'" + (st.cur && cung(st.cur.Id, b.Id) ? " class='is-chon'" : "") + "><div><b>" + E(tenKy(b)) + "</b><small>Tiến độ: " + (b.TienDo != null ? pt(b.TienDo, 0) : "—") + " · " + ("0" + kn).slice(-2) + " kiến nghị · " + E(b.NguoiBaoCao || b.NguoiTao || "") + "</small></div>" + chip + "</li>";
                }).join("") + "</ul>" : TRONG("Chưa có báo cáo nào.", "file-alt")));
        }
        function ve() {
            if (st.che === "tk") return veTK();
            var c = st.cur, sua = suaDuoc(), hm = hangMuc(), kn = st.hd.filter(function (x) { return x.Loai === "VIEC"; }), yk = st.hd.filter(function (x) { return x.Loai === "GHICHU"; });
            var gap = kn.filter(function (x) { return x.TrangThai === 1 && (mucCua(x.TieuDe).k === "KC" || x.QuaHan); });
            var dg = "daxDg" + Math.random().toString(36).slice(2, 7);
            var h = "<div class='dax-bcthanh'>" + gatChe() +
                "<div class='dax-gat' role='group' aria-label='Loại báo cáo'>" + Object.keys(LOAI_BC).map(function (k) { return "<button type='button' data-bc-loai='" + k + "' aria-pressed='" + (st.loai === k) + "'><i class='fas fa-" + LOAI_BC[k][1] + " mr-1' aria-hidden='true'></i>" + LOAI_BC[k][0] + "</button>"; }).join("") + "</div>" +
                "<label class='dax-ky'><i class='fas fa-calendar-alt' aria-hidden='true'></i>Kỳ báo cáo: " + (st.loai === "TUAN" ? "<b>" + dm(c.TuNgay) + " – " + dd(c.DenNgay) + "</b>" : "") +
                "<input type='date' data-bc-ky value='" + E(String((st.loai === "TUAN" ? c.TuNgay : c.DenNgay) || "").slice(0, 10)) + "' aria-label='Chọn ngày trong kỳ báo cáo'" + (sua && c.moi ? "" : " disabled") + "></label>" +
                "<span class='dax-nbc'><i class='fas fa-user-tie' aria-hidden='true'></i>Người báo cáo: <b>" + E(c.moi ? (o.hoTen || o.user || "Bạn") : (c.NguoiBaoCao || c.NguoiTao || "")) + "</b></span></div>";
            if (!c.moi) h += "<div class='dax-bcdang'><i class='fas fa-eye' aria-hidden='true'></i>Đang " + (sua ? "sửa" : "xem") + ": <b>" + E(tenKy(c)) + "</b>" + (c.TrangThai === 0 ? " (nháp)" : " · gửi " + dd(c.NgaySua || c.NgayTao)) +
                (laKyNay(c) ? "" : "<button type='button' class='btn btn-light border' data-bc-moi><i class='fas fa-plus mr-1' aria-hidden='true'></i>Báo cáo kỳ hiện tại</button>") + "</div>";
            h += "<div class='dax-bcluoi'><div>";
            // 01 khối lượng
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-tasks' aria-hidden='true'></i>01. Cập nhật khối lượng thực hiện</h3>" + (sua ? "<span class='dax-ccnut'>" + nutCC() + "<button type='button' class='btn btn-light border' data-bc-themhm><i class='fas fa-plus mr-1' aria-hidden='true'></i>Thêm hạng mục</button></span>" : "") + "</div>" +
                (st.ccTT ? "<div class='dax-ccghi'>" + st.ccTT + "</div>" : "") +
                (hm.length ? "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th class='giua'>#</th><th>Hạng mục công việc</th><th class='giua'>ĐVT</th><th class='so'>Khối lượng KH</th><th class='so'>Lũy kế kỳ trước</th><th class='so'>Kỳ này<br><small>(hoàn thành)</small></th><th class='so'>Lũy kế hoàn thành</th><th class='so'>Còn lại</th><th class='so'>Tỷ lệ HT</th></tr></thead><tbody>" +
                    hm.map(function (x, i) {
                        var k = String(x.Id).toLowerCase(), tr = luyTruoc(x.Id), ky = N(st.kl[k]), lk = tr + ky;
                        return "<tr data-hm='" + E(x.Id) + "'><td class='giua'>" + (i + 1) + "</td><td class='dax-ten' title='" + E(x.Ten) + "'>" + E(x.Ten) + (x.cc ? " <small class='text-muted'>(từ chấm công)</small>" : x.tu ? " <small class='text-muted'>(tự thêm)</small>" : "") + nutGhep(x, k, sua) + "</td><td class='giua'>" + E(x.DVT) + "</td><td class='so'>" + (x.KH ? n0(x.KH) : x.dongKH ? "<span class='dax-chuakh' title='" + (x.Gt ? "Dòng kế hoạch chưa nhập khối lượng" : "Công việc chấm công được tự đưa vào kế hoạch (giá trị 0đ), chưa có khối lượng") + " — chưa tính được tỷ lệ, không tính vào tiến độ ước tính'><i class='fas fa-exclamation-circle' aria-hidden='true'></i>Chưa có</span>" : "—") + "</td><td class='so'>" + n0(tr) + "</td>" +
                            "<td class='so'><div class='dax-klo'><input class='dax-kyn" + ((st.ng[k] || {}).Nguon === "TAY" ? " is-tay" : "") + "' inputmode='decimal' data-bc-kl='" + E(x.Id) + "' value='" + (ky ? nKL(ky) : "") + "' aria-label='Khối lượng kỳ này: " + E(x.Ten) + "'" + (sua ? "" : " readonly") + "><span data-c='mk'>" + dauKL(k, sua) + "</span></div></td>" +
                            "<td class='so' data-c='lk'>" + nKL(lk) + "</td><td class='so' data-c='cl'>" + (x.KH ? nKL(Math.max(0, x.KH - lk)) : "—") + "</td><td class='so' data-c='tl'>" + chipTL(x.KH ? lk * 100 / x.KH : null) + "</td></tr>";
                    }).join("") + "</tbody></table></div>" + ghiChuaKH(hm)
                    : TRONG("Dự án chưa có kế hoạch chi phí để lấy hạng mục. Bấm «Thêm hạng mục» để tự nhập khối lượng.", "clipboard-list")) + "</section>";
            // 02 báo cáo nhanh
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-bolt' aria-hidden='true'></i>02. Báo cáo nhanh dự án</h3><span class='dax-chip' data-t='info' data-bc-td>Tiến độ ước tính: " + pt(tienDoChung(hm), 0) + "</span></div>" +
                "<div class='dax-dg' role='radiogroup' aria-label='Đánh giá tiến độ'><b>Đánh giá tiến độ:</b>" + Object.keys(DGIA).map(function (k) { var on = (c.DanhGia || "DUNG") === k; return "<label class='" + (on ? "is-chon" : "") + "'><input type='radio' name='" + dg + "' value='" + k + "'" + (on ? " checked" : "") + (sua ? "" : " disabled") + ">" + DGIA[k][0] + "</label>"; }).join("") + "</div>" +
                "<div class='dax-ba'>" + [["NoiDung", "clipboard-check", "Kết quả thực hiện trong kỳ", true, "Đã hoàn thành…, đạt…, chất lượng…"], ["KhoKhan", "exclamation-triangle", "Khó khăn, vướng mắc", false, "Nhân sự, thiết bị, tài liệu, phối hợp…"], ["KeHoachTiep", "calendar-alt", "Kế hoạch thực hiện kỳ tiếp theo", true, "Khối lượng dự kiến từng hạng mục, việc ưu tiên…"]].map(function (f) {
                    return "<div><label for='" + dg + f[0] + "'><i class='fas fa-" + f[1] + "' aria-hidden='true'></i>" + f[2] + (f[3] ? " <em>*</em>" : "") + "</label><textarea id='" + dg + f[0] + "' data-bc-f='" + f[0] + "' maxlength='8000' placeholder='" + E(f[4]) + "'" + (sua ? "" : " readonly") + ">" + E(c[f[0]] || "") + "</textarea></div>";
                }).join("") + "</div></section>";
            // 03 phát sinh – kiến nghị
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-flag' aria-hidden='true'></i>03. Phát sinh – Kiến nghị – Đề xuất</h3><button type='button' class='btn btn-light border' data-bc-kn=''><i class='fas fa-plus mr-1' aria-hidden='true'></i>Thêm phát sinh / kiến nghị</button></div>" +
                (kn.length ? "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th class='giua'>#</th><th>Nội dung vấn đề / kiến nghị</th><th class='giua'>Mức độ</th><th>Đề xuất / kiến nghị</th><th>Người xử lý</th><th class='giua'>Hạn xử lý</th><th class='giua'>Trạng thái</th><th class='giua'>Thao tác</th></tr></thead><tbody>" +
                    kn.map(function (x, i) {
                        var m = mucCua(x.TieuDe), t = ttKN(x), toi = cung(x.NguoiTao, o.user) || cung(x.NguoiDuocGiaoTk, o.user) || cung(o.user, "ceo");
                        return "<tr><td class='giua'>" + (i + 1) + "</td><td class='dax-ten' title='" + E(m.ten) + "'>" + E(m.ten) + "</td><td class='giua'><span class='dax-chip' data-t='" + MUC[m.k][1] + "'><i class='fas fa-" + MUC[m.k][2] + "' aria-hidden='true'></i>" + MUC[m.k][0] + "</span></td>" +
                            "<td title='" + E(x.NoiDung) + "'>" + E(String(x.NoiDung || "").slice(0, 160)) + "</td><td>" + E(x.NguoiDuocGiao || "—") + "</td><td class='giua" + (x.QuaHan ? " text-danger font-weight-bold" : "") + "'>" + (x.HanXuLy ? dd(x.HanXuLy) : "—") + "</td>" +
                            "<td class='giua'><span class='dax-chip' data-t='" + t[1] + "'>" + t[0] + "</span></td><td class='giua text-nowrap'>" +
                            (toi && x.TrangThai === 1 ? "<button type='button' class='btn btn-link' data-bc-kn='" + E(x.Id) + "' title='Sửa' aria-label='Sửa kiến nghị'><i class='fas fa-pen' aria-hidden='true'></i></button><button type='button' class='btn btn-link text-success' data-bc-knxong='" + E(x.Id) + "' title='Đã xử lý' aria-label='Đánh dấu đã xử lý'><i class='fas fa-check' aria-hidden='true'></i></button>" : "") +
                            (cung(x.NguoiTao, o.user) || cung(o.user, "ceo") ? "<button type='button' class='btn btn-link text-danger' data-bc-knxoa='" + E(x.Id) + "' title='Xoá' aria-label='Xoá kiến nghị'><i class='fas fa-trash-alt' aria-hidden='true'></i></button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div>" : TRONG("Chưa có phát sinh / kiến nghị.", "flag")) + "</section>";
            // tệp + nút
            h += "<div class='dax-bccuoi'><button type='button' class='dax-bctep' data-bc-tep><i class='fas fa-paperclip' aria-hidden='true'></i>Tài liệu, hình ảnh minh chứng" + (c.Id ? " <b data-bc-sotep></b>" : " (lưu nháp để đính kèm)") + "</button>" +
                "<div class='dax-bcghi'><button type='button' class='btn btn-light border' data-bc-in title='In báo cáo khổ A4 (chọn «Lưu thành PDF» để gửi)'><i class='fas fa-print mr-1' aria-hidden='true'></i>In báo cáo</button>" +
                (sua ? (c.TrangThai !== 1 ? "<button type='button' class='btn btn-light border' data-bc-luu='0'><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu nháp</button>" : "") +
                    "<button type='button' class='btn btn-primary' data-bc-luu='1'><i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>" + (c.TrangThai === 1 ? "Cập nhật báo cáo" : "Gửi báo cáo") + "</button>" : "") + "</div></div>";
            h += "</div><aside>";
            h += "<section class='dax-hop' data-k='ls'></section>";
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-exclamation-triangle' aria-hidden='true' style='color:var(--color-danger,#d9534f)'></i>Vấn đề cần xử lý gấp (" + ("0" + gap.length).slice(-2) + ")</h3></div>" +
                (gap.length ? gap.map(function (x) { var m = mucCua(x.TieuDe); return "<div class='dax-gap' role='button' tabindex='0' data-bc-kn='" + E(x.Id) + "'><b><i class='fas fa-calendar-times' aria-hidden='true'></i>" + E(m.ten) + "<span class='dax-chip' data-t='" + MUC[m.k][1] + "'>" + MUC[m.k][0] + "</span></b>" + (x.NoiDung ? "<p>" + E(String(x.NoiDung).slice(0, 200)) + "</p>" : "") + "<small><span><i class='fas fa-user mr-1' aria-hidden='true'></i>Người xử lý: " + E(x.NguoiDuocGiao || "—") + "</span><span" + (x.QuaHan ? " class='is-xau'" : "") + "><i class='far fa-calendar mr-1' aria-hidden='true'></i>Hạn: " + (x.HanXuLy ? dd(x.HanXuLy) : "—") + "</span></small></div>"; }).join("") : TRONG("Không có vấn đề khẩn cấp.", "check-circle")) + "</section>";
            var ykHien = st.hetYk ? yk : yk.slice(0, 4);
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-comments' aria-hidden='true'></i>Ý kiến chỉ đạo / phản hồi</h3>" + (yk.length > 4 ? "<button type='button' class='btn btn-link p-0' data-bc-hetyk>" + (st.hetYk ? "Thu gọn" : "Xem tất cả (" + yk.length + ")") + "</button>" : "") + "</div><div class='dax-yk'>" +
                (ykHien.length ? "<ul>" + ykHien.map(function (x) { return "<li>" + E(x.NoiDung || x.TieuDe) + "<small>" + E(x.TenNguoiTao || x.NguoiTao || "") + " · " + dd(x.NgayTao) + "</small></li>"; }).join("") + "</ul>" : "") +
                "<label class='sr-only' for='" + dg + "yk'>Ý kiến chỉ đạo</label><textarea id='" + dg + "yk' data-bc-yk maxlength='4000' placeholder='Nhập ý kiến chỉ đạo, phản hồi…'></textarea><button type='button' class='btn btn-primary' data-bc-guiyk><i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>Gửi ý kiến</button></div></section>";
            h += "</aside></div>";
            $el.html(h); veLs(); demTep(); canCC();
        }
        /* ---- 06/12 tối: «Kỳ này» tự lấy từ chấm công; sửa tay → đánh dấu + lịch sử (SP ghi khi Lưu) + lấy lại tự động ---- */
        function lam3(v) { return Math.round(N(v) * 1000) / 1000; }
        function soCC(k) { return st.ccMap && st.ccMap[k] ? lam3(st.ccMap[k].KL) : null; }   // số chấm công hiện tại (null = chưa đọc / kỳ này không có)
        function dauKL(k, sua) {
            var g = st.ng[k] || {}, cc = st.ccMap && st.ccMap[k], td = soCC(k), h = "";
            if (td == null) td = g.TuDong;
            if (g.Nguon === "CC") h += "<i class='fas fa-magic dax-mk-cc' title='" + E("Tự động từ chấm công" + (cc ? ": " + nKL(cc.KL) + " (" + cc.SoNguoi + " người · " + cc.SoNgay + " ngày · " + cc.Cv.join(", ") + ")" : g.TuDong != null ? ": " + nKL(g.TuDong) : "")) + "' aria-label='Tự động từ chấm công'></i>";
            else if (g.Nguon === "TAY") {
                h += "<i class='fas fa-pen dax-mk-tay' title='" + E("Sửa tay" + (td != null ? " — số chấm công: " + nKL(td) : " (kỳ này không có chấm công)")) + "' aria-label='Sửa tay'></i>";
                if (sua && td != null) h += "<button type='button' class='btn btn-link' data-bc-tudong='" + E(k) + "' title='" + E("Lấy lại số tự động (" + nKL(td) + ")") + "' aria-label='Lấy lại số tự động'><i class='fas fa-undo-alt' aria-hidden='true'></i></button>";
            }
            if (st.cur && st.cur.Id && g.Nguon) h += "<button type='button' class='btn btn-link' data-bc-lskl='" + E(k) + "' title='Lịch sử sửa khối lượng' aria-label='Lịch sử sửa khối lượng'><i class='fas fa-history' aria-hidden='true'></i></button>";
            return h;
        }
        function soTay() { var n = 0; Object.keys(st.ng).forEach(function (k) { if (st.ng[k].Nguon === "TAY" && soCC(k) != null && st.ccMap[k]) n++; }); return n; }
        function nutCC() {
            var h = "", n = soTay();
            if (st.ccLech) h += "<button type='button' class='btn btn-light border' data-bc-capnhatcc title='Báo cáo đã gửi: số tự động lúc gửi khác số chấm công hiện tại'><i class='fas fa-sync-alt mr-1' aria-hidden='true'></i>Cập nhật theo chấm công (" + st.ccLech + ")</button>";
            if (n) h += "<button type='button' class='btn btn-light border' data-bc-tudongall><i class='fas fa-undo-alt mr-1' aria-hidden='true'></i>Lấy lại tự động (" + n + ")</button>";
            return h;
        }
        function canCC() {
            if (st.che !== "bc" || !st.cur || !suaDuoc()) return;
            var key = String(st.cur.TuNgay).slice(0, 10) + "|" + String(st.cur.DenNgay).slice(0, 10);
            if (st.ccKey === key) return; st.ccKey = key;
            st.ccMap = null; st.ccThem = []; st.ccLech = 0; st.ccTT = "<i class='fas fa-spinner fa-spin mr-1' aria-hidden='true'></i>Đang lấy khối lượng từ chấm công…"; $el.find(".dax-ccghi").html(st.ccTT);
            bctd("KLCC", { DuAnId: o.duAnId, TuNgay: key.slice(0, 10), DenNgay: key.slice(11), KeHoachId: st.kh && st.kh.KeHoach ? st.kh.KeHoach.Id : null })
                .done(function (B2) { if (st.ccKey === key) apCC((B2 && B2[0]) || []); })
                .fail(function (m) { if (st.ccKey !== key) return; st.ccTT = "<i class='fas fa-exclamation-circle mr-1' aria-hidden='true'></i>Không lấy được chấm công: " + E(m); $el.find(".dax-ccghi").html(st.ccTT); });
        }
        function apCC(rows) {
            var ke = {}, m = {}, nguoi = 0, cv = 0; st.ccLK = {};
            ((st.kh && st.kh.KeHoach && st.kh.KeHoach.ChiTiet) || []).forEach(function (x) { ke[String(x.Id).toLowerCase()] = 1; });
            rows.forEach(function (r) {
                if (r.DongKeHoachId && r.CachNoi === "LIENKET") st.ccLK[String(r.DongKeHoachId).toLowerCase()] = 1;   // dòng đã nối công việc chấm công (kể cả KL kỳ này = 0) → luôn hiện
                if (!N(r.KL)) return; cv++; nguoi = Math.max(nguoi, N(r.SoNguoi));
                var id = r.DongKeHoachId && ke[String(r.DongKeHoachId).toLowerCase()] ? r.DongKeHoachId : "CV:" + r.CongViecId, k = String(id).toLowerCase();
                if (id.indexOf("CV:") === 0 && !st.ccThem.some(function (x) { return cung(x.Id, id); })) st.ccThem.push({ Id: id, Ten: r.TenGoi || "Công việc", DVT: "", KH: 0, Gt: 0, cc: true, CvId: r.CongViecId });
                var g = m[k] || (m[k] = { KL: 0, SoNguoi: 0, SoNgay: 0, Cv: [], LK: [] });
                if (r.CachNoi === "LIENKET" && g.LK.indexOf(r.TenGoi) < 0) g.LK.push(r.TenGoi);
                g.KL += N(r.KL) * (r.HeSo == null ? 1 : N(r.HeSo)); g.SoNguoi = Math.max(g.SoNguoi, N(r.SoNguoi)); g.SoNgay = Math.max(g.SoNgay, N(r.SoNgay)); if (g.Cv.indexOf(r.TenGoi) < 0) g.Cv.push(r.TenGoi);
            });
            st.ccMap = m;
            var nhap = st.cur.moi || st.cur.TrangThai === 0, lech = 0, khoa = {};
            Object.keys(m).concat(Object.keys(st.ng)).forEach(function (k) {
                if (khoa[k]) return; khoa[k] = 1;
                var g = st.ng[k] || (st.ng[k] = {}), v = soCC(k);
                if (g.Nguon === "TAY") { if (nhap) g.TuDong = v; return; }
                if (!v && !g.Nguon) { delete st.ng[k]; return; }
                if (nhap) { st.kl[k] = v || 0; g.Nguon = "CC"; g.TuDong = v || 0; }
                else if (lam3(st.kl[k]) !== lam3(v)) lech++;
            });
            st.ccLech = lech;
            st.ccTT = cv ? "<i class='fas fa-magic mr-1' aria-hidden='true'></i>«Kỳ này» tự lấy từ chấm công dự án trong kỳ (" + cv + " công việc · tối đa " + nguoi + " người/công việc). Sửa tay được — ô sửa tay có dấu <i class='fas fa-pen dax-mk-tay' aria-hidden='true'></i>, lịch sử lưu khi Lưu nháp / Gửi."
                : "<i class='fas fa-info-circle mr-1' aria-hidden='true'></i>Kỳ này chưa có chấm công khối lượng của dự án — nhập tay «Kỳ này».";
            giuNhap(); ve();
        }
        /* ---- 06/12 khuya: ghép việc «(từ chấm công)» vào dòng kế hoạch — API sẵn có Chi phí dự án › khcp-lienket
           (DUAN_KEHOACH_CHIPHI_CONGVIEC + lịch sử _LS, quyền Cập nhật «Quản lý chi phí dự án»); cùng liên kết với tab «Theo công việc (sản lượng)» ---- */
        function dongKH() {
            var ct = (st.kh && st.kh.KeHoach && st.kh.KeHoach.ChiTiet) || [], dr = ct.filter(function (x) { return x.IsDauRa; });
            return dr.concat(ct.filter(function (x) { return !x.IsDauRa; }));   // đầu ra trước, rồi các dòng khác
        }
        // 06/12 khuya — dòng kế hoạch chưa có khối lượng (công việc chấm công tự thêm 0đ, sp_DUAN_KHCP_TuThemCongViec): nói rõ + lối sang Kế hoạch chi phí
        function ghiChuaKH(hm) {
            var ds = hm.filter(function (x) { return x.dongKH && !x.KH; }), n = ds.length, n0d = ds.filter(function (x) { return !x.Gt; }).length;
            var an = st.anCP ? "<span class='text-muted'><i class='fas fa-eye-slash mr-1' aria-hidden='true'></i>Ẩn " + st.anCP + " dòng kế hoạch chỉ là chi phí (không có khối lượng, chưa có chấm công — vd tạm ứng công tác).</span>" : "";
            if (!n) return an ? "<div class='dax-ccghi dax-chuakh-ghi'>" + an + "</div>" : "";
            return "<div class='dax-ccghi dax-chuakh-ghi'><span><i class='fas fa-info-circle mr-1' aria-hidden='true'></i>" + n + " hạng mục chưa có khối lượng kế hoạch" + (n0d ? " (" + (n0d === n ? "đều là" : "trong đó " + n0d) + " công việc chấm công tự đưa vào kế hoạch, giá trị 0đ)" : "") + " — chưa tính được tỷ lệ, không tính vào tiến độ ước tính. Cập nhật khối lượng" + (n0d ? ", đơn giá" : "") + " ở kế hoạch chi phí.</span>" + an +
                "<button type='button' class='btn btn-light border' data-bc-mokh><i class='fas fa-coins mr-1' aria-hidden='true'></i>Mở kế hoạch chi phí</button></div>";
        }
        function nutGhep(x, k, sua) {
            if (!sua || !st.ccMap || !dongKH().length) return "";
            if (x.cc && String(x.Id).indexOf("CV:") === 0)
                return " <button type='button' class='btn btn-link dax-ghep' data-bc-ghep='" + E(x.Id) + "' title='Ghép công việc chấm công này vào một dòng kế hoạch' aria-label='Ghép vào dòng kế hoạch'><i class='fas fa-link' aria-hidden='true'></i><span>Ghép kế hoạch</span></button>";
            var g = st.ccMap[k];
            if (g && g.LK && g.LK.length)
                return " <button type='button' class='btn btn-link dax-ghep is-bo' data-bc-boghep='" + E(x.Id) + "' title='" + E("Đã ghép: " + g.LK.join(", ") + " — bấm để bỏ ghép") + "' aria-label='Bỏ ghép công việc chấm công'><i class='fas fa-link' aria-hidden='true'></i><span>" + E(g.LK.join(", ")) + "</span><i class='fas fa-times dax-ghepx' aria-hidden='true'></i></button>";
            return "";
        }
        function ghiLK(ds) {
            return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/khcp-lienket", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
                data: JSON.stringify({ DuAnId: o.duAnId, DanhSach: JSON.stringify(ds) }) })
                .then(function (r) {
                    if (!r || !r.Success) return $.Deferred().reject((r && r.Message) || "Không lưu được liên kết.").promise();
                    if (r.Result && r.Result.SoDong === 0) return $.Deferred().reject("Không ghép được: dòng kế hoạch hoặc công việc không còn trong hệ thống (kế hoạch đã đổi phiên bản?). Tải lại rồi thử lại.").promise();
                    return r.Result;
                },
                      function (x) { return $.Deferred().reject(x && x.status === 403 ? "Bạn chưa có quyền Cập nhật «Quản lý chi phí dự án» để ghép công việc." : "Lỗi kết nối máy chủ.").promise(); });
        }
        function sauGhep(boKey) {
            if (boKey && (st.ng[boKey] || {}).Nguon !== "TAY") { delete st.kl[boKey]; delete st.ng[boKey]; }
            st.ccKey = null; canCC();
        }
        function moGhep(cvKey) {
            var x = hangMuc().filter(function (z) { return cung(z.Id, cvKey); })[0]; if (!x) return;
            var ds = dongKH(), chon = null, tim = "";
            var w = cuaSo("Ghép vào dòng kế hoạch — " + x.Ten, "link"); w.$t.css("display", "block");
            w.$c.html("<button type='button' class='btn btn-light border' data-dong>Đóng</button><button type='button' class='btn btn-primary' data-ghep disabled><i class='fas fa-link mr-1' aria-hidden='true'></i>Ghép</button>");
            function veDs() {
                var q = chuan(tim), l = ds.filter(function (d) { return !q || chuan(d.NoiDungChi).indexOf(q) >= 0; });
                w.$t.find(".dax-ghepds").html(l.length ? l.map(function (d) {
                    var k = String(d.Id).toLowerCase(), g = st.ccMap && st.ccMap[k];
                    return "<label class='dax-ghepdong" + (cung(chon, d.Id) ? " is-on" : "") + "'><input type='radio' name='daxghep' value='" + E(d.Id) + "'" + (cung(chon, d.Id) ? " checked" : "") + ">" +
                        "<span><b>" + E(d.NoiDungChi) + "</b><small>" + E(d.DVT || "") + (N(d.KhoiLuong) || N(d.SoLuong) ? " · KH " + n0(N(d.KhoiLuong) || N(d.SoLuong)) : "") + "</small>" +
                        (g && g.LK && g.LK.length ? "<small class='dax-ghepcb'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Đang ghép «" + E(g.LK.join(", ")) + "» — ghép mới sẽ thay</small>"
                            : g ? "<small class='text-muted'>Đang nhận chấm công «" + E(g.Cv.join(", ")) + "» (trùng tên)</small>" : "") + "</span></label>";
                }).join("") : TRONG("Không có dòng kế hoạch phù hợp.", "search"));
            }
            w.$t.html("<p class='dax-ghepghi'><i class='fas fa-info-circle mr-1' aria-hidden='true'></i>Chấm công «" + E(x.Ten) + "» sẽ cộng vào «Kỳ này» của dòng kế hoạch được chọn (mọi báo cáo về sau, kể cả theo dõi chi phí). Lưu lịch sử người ghép; bỏ ghép được bất cứ lúc nào.</p>" +
                "<input type='search' class='form-control dax-ghepTim' placeholder='Tìm dòng kế hoạch…' aria-label='Tìm dòng kế hoạch'><div class='dax-ghepds'></div>");
            veDs();
            w.$t.on("input", ".dax-ghepTim", function () { tim = this.value; veDs(); })
                .on("change", "input[name=daxghep]", function () { chon = this.value; w.$c.find("[data-ghep]").prop("disabled", false); veDs(); });
            w.$c.find("[data-dong]").on("click", w.dong);
            w.$c.find("[data-ghep]").on("click", function () {
                var $b = $(this).prop("disabled", true), cvId = x.CvId || String(x.Id).slice(3);
                ghiLK([{ DongId: chon, CongViecId: cvId, HeSo: 1 }]).done(function () { w.dong(); bao("Đã ghép «" + x.Ten + "» vào dòng kế hoạch.", "ok"); sauGhep(String(x.Id).toLowerCase()); })
                    .fail(function (m) { bao(m); $b.prop("disabled", false); });
            });
        }
        function boGhep(k) {
            var g = st.ccMap && st.ccMap[String(k).toLowerCase()], x = hangMuc().filter(function (z) { return cung(z.Id, k); })[0];
            if (!g || !x || !window.confirm("Bỏ ghép «" + g.LK.join(", ") + "» khỏi dòng «" + x.Ten + "»?\nChấm công sẽ hiện lại thành hạng mục riêng; lịch sử ghép vẫn giữ.")) return;
            ghiLK([{ DongId: x.Id, CongViecId: null }]).done(function () { bao("Đã bỏ ghép.", "ok"); sauGhep(); }).fail(function (m) { bao(m); });
        }
        function moLsKL(k) {
            var x = hangMuc().filter(function (z) { return cung(z.Id, k); })[0] || { Ten: k };
            var w = cuaSo("Lịch sử khối lượng — " + x.Ten, "history"); w.$t.css("display", "block").html(DANG("Đang đọc lịch sử…"));
            w.$c.html("<button type='button' class='btn btn-light border' data-dong>Đóng</button>"); w.$c.find("[data-dong]").on("click", w.dong);
            var nguon = function (v) { return v === "CC" ? "<span class='dax-chip' data-t='ok'>Tự động</span>" : v === "TAY" ? "<span class='dax-chip' data-t='warn'>Sửa tay</span>" : "—"; };
            bctd("LS", { Id: st.cur.Id, HangMucId: x.Id || k }).done(function (B2) {
                var r = (B2 && B2[0]) || [];
                w.$t.html(r.length ? "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th>Thời gian</th><th>Người sửa</th><th class='so'>Cũ</th><th class='so'>Mới</th><th>Nguồn</th><th class='so'>Số chấm công</th></tr></thead><tbody>" +
                    r.map(function (l) { var t = new Date(l.NgaySua); return "<tr><td>" + dd(t) + " " + ("0" + t.getHours()).slice(-2) + ":" + ("0" + t.getMinutes()).slice(-2) + "</td><td>" + E(l.TenNguoiSua || l.NguoiSua) + "</td><td class='so'>" + (l.GiaTriCu == null ? "—" : nKL(l.GiaTriCu)) + "</td><td class='so'><b>" + (l.GiaTriMoi == null ? "—" : nKL(l.GiaTriMoi)) + "</b></td><td>" + nguon(l.NguonCu) + " → " + nguon(l.NguonMoi) + "</td><td class='so'>" + (l.TuDong == null ? "—" : nKL(l.TuDong)) + "</td></tr>"; }).join("") + "</tbody></table></div>"
                    : TRONG("Chưa có lần sửa nào được lưu cho hạng mục này.", "history"));
            }).fail(function (m) { w.$t.html(TRONG(m, "exclamation-circle")); });
        }
        function gatChe() { return "<div class='dax-gat' role='group' aria-label='Báo cáo / Thống kê'><button type='button' data-bc-che='bc' aria-pressed='" + (st.che === "bc") + "'><i class='fas fa-file-alt mr-1' aria-hidden='true'></i>Báo cáo</button><button type='button' data-bc-che='tk' aria-pressed='" + (st.che === "tk") + "'><i class='fas fa-chart-bar mr-1' aria-hidden='true'></i>Thống kê</button></div>"; }
        function demTep() {
            if (!st.cur.Id) return;
            napSBKT().then(function (K) { return K.api("dinh-kem-dem", { RefType: "BCTD", Ids: [st.cur.Id] }, "/TienDoDuAn/BctdDinhKem/"); }).then(function (m) {
                var n = 0; if (m) Object.keys(m).forEach(function (k) { if (cung(k, st.cur.Id)) n = N(m[k]); });
                $el.find("[data-bc-sotep]").text("(" + n + " tệp)");
            }, function () { });
        }
        function napSBKT() {
            if (window.SBKT) return Promise.resolve(window.SBKT);
            return new Promise(function (ok, loi) { $.ajax({ url: "/js/sb-kt-congcu.js", dataType: "script", cache: true, global: false }).done(function () { window.SBKT ? ok(window.SBKT) : loi(); }).fail(loi); });
        }
        function gom(tt) {
            var hm = hangMuc(), c = st.cur;
            return {
                Id: c.Id || null, DuAnId: o.duAnId, Loai: st.loai, TuNgay: String(c.TuNgay).slice(0, 10), DenNgay: String(c.DenNgay).slice(0, 10), TrangThai: tt,
                DanhGia: $el.find(".dax-dg input:checked").val() || "DUNG",
                NoiDung: $.trim($el.find("[data-bc-f='NoiDung']").val() || ""), KhoKhan: $.trim($el.find("[data-bc-f='KhoKhan']").val() || ""), KeHoachTiep: $.trim($el.find("[data-bc-f='KeHoachTiep']").val() || ""),
                KhoiLuong: hm.filter(function (x) { var k = String(x.Id).toLowerCase(); return x.tu || N(st.kl[k]) || (st.ng[k] && st.ng[k].Nguon); }).map(function (x) {
                    var k = String(x.Id).toLowerCase(), g = st.ng[k] || {}, ky = N(st.kl[k]);
                    return { Id: x.Id, Ten: x.Ten, DVT: x.DVT, KH: x.KH, Ky: ky, Nguon: g.Nguon || (ky ? "TAY" : null), TuDong: g.TuDong != null ? g.TuDong : null };
                }),
                TienDo: Math.round(tienDoChung(hm) * 10) / 10
            };
        }
        function luu(tt, $b) {
            var x = gom(tt);
            if (tt === 1 && !x.NoiDung) { bao("Nhập «Kết quả thực hiện trong kỳ»."); $el.find("[data-bc-f='NoiDung']").trigger("focus"); return $.Deferred().reject().promise(); }
            if (tt === 1 && !x.KeHoachTiep) { bao("Nhập «Kế hoạch thực hiện kỳ tiếp theo»."); $el.find("[data-bc-f='KeHoachTiep']").trigger("focus"); return $.Deferred().reject().promise(); }
            if ($b) $b.prop("disabled", true);
            return bctd("LUU", x).then(function (r) {
                var id = ((r[0] || [])[0] || {}).Id || x.Id; bao(tt === 1 ? "Đã gửi báo cáo dự án." : "Đã lưu nháp báo cáo.", "ok"); if (tt === 1) dongNhacBC(o.duAnId, x, o.user);
                B.xoa("ds"); tai(id); return id;
            }, function (m) { if ($b) $b.prop("disabled", false); bao(m); return $.Deferred().reject().promise(); });
        }
        function moKN(id) {
            var x = id ? st.hd.filter(function (z) { return cung(z.Id, id); })[0] : null, m = mucCua(x && x.TieuDe), w = cuaSo(x ? "Sửa phát sinh / kiến nghị" : "Thêm phát sinh / kiến nghị", "flag");
            w.$t.css("display", "block").html("<div class='dax-buoc'><div class='dax-o'><div><label for='daxKnTen'>Nội dung vấn đề / kiến nghị <em>*</em></label><input id='daxKnTen' maxlength='280' value='" + E(m.ten) + "'></div>" +
                "<div><label>Mức độ</label><div class='dax-loai' role='radiogroup' aria-label='Mức độ'>" + Object.keys(MUC).map(function (k) { return "<label class='" + (m.k === k ? "is-chon" : "") + "'><input type='radio' name='daxKnMuc' value='" + k + "'" + (m.k === k ? " checked" : "") + ">" + MUC[k][0] + "</label>"; }).join("") + "</div></div>" +
                "<div><label for='daxKnDx'>Đề xuất / kiến nghị</label><textarea id='daxKnDx' rows='3' maxlength='4000'>" + E(x ? x.NoiDung : "") + "</textarea></div>" +
                "<div class='dax-o c2 dax-o-hep'><div><label for='daxKnNguoi'>Người xử lý <em>*</em></label><select id='daxKnNguoi'><option value=''>Đang tải…</option></select></div><div><label for='daxKnHan'>Hạn xử lý <em>*</em></label><input id='daxKnHan' type='date' value='" + (x && x.HanXuLy ? iso(ngayD(x.HanXuLy)) : iso(new Date(homNay().getTime() + 2 * 864e5))) + "'></div></div></div>" +
                "<p class='small text-muted mb-0 mt-2'><i class='fas fa-info-circle mr-1' aria-hidden='true'></i>Người xử lý nhận việc trong «Hoạt động của tôi» kèm liên kết về dự án.</p></div>");
            w.$c.html("<button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-luu><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu</button>");
            w.$c.find("[data-dong]").on("click", w.dong);
            w.$t.on("change", "input[name='daxKnMuc']", function () { w.$t.find(".dax-loai label").removeClass("is-chon"); $(this).closest("label").addClass("is-chon"); });
            B.nguoi().done(function (ds) {
                w.$t.find("#daxKnNguoi").html("<option value=''>— Chọn người xử lý —</option>" + (ds || []).map(function (u) { return "<option value='" + E(u.Id) + "'" + (x && cung(x.NguoiDuocGiaoId, u.Id) ? " selected" : "") + ">" + E((u.HoTen || "").trim() || u.UserName) + " (" + E(u.UserName) + ")</option>"; }).join(""));
                if (window.kendo && $.fn.kendoDropDownList) w.$t.find("#daxKnNguoi").kendoDropDownList({ filter: "contains", height: 320 });
            }).fail(function (t) { w.$t.find("#daxKnNguoi").html("<option value=''>" + E(t) + "</option>"); });
            setTimeout(function () { w.$t.find("#daxKnTen").trigger("focus"); }, 50);
            w.$c.find("[data-luu]").on("click", function () {
                var ten = $.trim(w.$t.find("#daxKnTen").val() || ""), nguoi = w.$t.find("#daxKnNguoi").val(), han = w.$t.find("#daxKnHan").val(), muc = w.$t.find("input[name='daxKnMuc']:checked").val() || "BT", $b = $(this);
                if (!ten) return bao("Nhập nội dung vấn đề / kiến nghị."); if (!nguoi) return bao("Chọn người xử lý."); if (!han) return bao("Chọn hạn xử lý.");
                $b.prop("disabled", true);
                hdApi("luu", { Id: x ? x.Id : null, RefType: "DUAN_BAOCAO", RefId: o.duAnId, RefTen: ((o.ma ? o.ma + " · " : "") + (o.ten || "")).slice(0, 900), RefUrl: "/QuanLyDuAn/Index#sbxem=" + o.duAnId + "&tab=baocao",
                    Loai: "VIEC", TieuDe: "[" + MUC[muc][0] + "] " + ten, NoiDung: $.trim(w.$t.find("#daxKnDx").val() || ""), HanXuLy: han, NguoiDuocGiaoId: nguoi })
                    .then(function () { w.dong(); bao("Đã lưu phát sinh / kiến nghị.", "ok"); B.xoa("hd"); taiHd(); }, function (m) { $b.prop("disabled", false); bao(m); });
            });
        }
        function taiHd() { B.hd().done(function (hd) { st.hd = hd || []; giuNhap(); ve(); o.capNhatKpiBc && o.capNhatKpiBc(st.hd); }); }
        function giuNhap() {   // vẽ lại không mất chữ đang gõ
            if (!st.cur || !suaDuoc()) return;
            ["NoiDung", "KhoKhan", "KeHoachTiep"].forEach(function (f) { var $t = $el.find("[data-bc-f='" + f + "']"); if ($t.length) st.cur[f] = $t.val(); });
            var $r = $el.find(".dax-dg input:checked"); if ($r.length) st.cur.DanhGia = $r.val();
        }
        function veTK() {
            var gui = st.ds.filter(function (b) { return b.TrangThai === 1; }).sort(function (a, b) { return (ngayD(a.DenNgay) || 0) - (ngayD(b.DenNgay) || 0); });
            var kn = st.hd.filter(function (x) { return x.Loai === "VIEC"; }), cho = kn.filter(function (x) { return x.TrangThai === 1; }), qh = cho.filter(function (x) { return x.QuaHan; });
            var cuoi = gui[gui.length - 1], hm = hangMuc(), luyTat = function (id) { var s = 0; gui.forEach(function (b) { docKL(b).forEach(function (x) { if (cung(x.Id, id)) s += N(x.Ky); }); }); return s; };
            var tlChung = (function () { var w = 0, s = 0; hm.forEach(function (h) { if (!(h.KH > 0)) return; var ww = h.Gt || 1; w += ww; s += ww * Math.min(100, luyTat(h.Id) * 100 / h.KH); }); return w ? s / w : null; })();
            var soDg = { DUNG: 0, CHAM: 0, RUIRO: 0 }; gui.forEach(function (b) { if (soDg[b.DanhGia] != null) soDg[b.DanhGia]++; });
            // 06/12 khuya: nguồn số khối lượng trong báo cáo đã gửi (tự động từ chấm công / sửa tay) + % khối lượng lũy kế đến từng kỳ
            var nCC = 0, nTay = 0; gui.forEach(function (b) { docKL(b).forEach(function (z) { if (!N(z.Ky)) return; if (z.Nguon === "CC") nCC++; else if (z.Nguon === "TAY") nTay++; }); });
            var tlDen = function (bc) {
                var den = ngayD(bc.DenNgay) || 0, w = 0, sm = 0;
                hm.forEach(function (x) { if (!(x.KH > 0)) return; var lk = 0; gui.forEach(function (b) { if ((ngayD(b.DenNgay) || 0) > den) return; docKL(b).forEach(function (z) { if (cung(z.Id, x.Id)) lk += N(z.Ky); }); }); var ww = x.Gt || 1; w += ww; sm += ww * Math.min(100, lk * 100 / x.KH); });
                return w ? sm / w : null;
            };
            function the(icon, nhan, so, phu, lop) { return "<div class='dax-the'><i class='fas fa-" + icon + "' aria-hidden='true'></i><div class='dax-tg'><small>" + E(nhan) + "</small><b>" + so + "</b>" + (phu ? "<em class='" + (lop || "") + "'>" + E(phu) + "</em>" : "") + "</div></div>"; }
            var h = "<div class='dax-bcthanh'>" + gatChe() + "<button type='button' class='btn btn-light border' data-bc-xuat><i class='fas fa-file-excel mr-1' aria-hidden='true'></i>Xuất Excel</button></div>" +
                "<div class='dax-tkkpi'>" + the("file-alt", "Báo cáo đã gửi", gui.length, cuoi ? "Gần nhất: " + tenKy(cuoi) : "Chưa có báo cáo") +
                the("tasks", "Khối lượng hoàn thành", tlChung == null ? "—" : pt(tlChung, 1), hm.length + " hạng mục" + (nCC + nTay ? " · " + Math.round(nCC * 100 / (nCC + nTay)) + "% số từ chấm công" : "")) +
                the("flag", "Kiến nghị chờ xử lý", cho.length, qh.length ? qh.length + " quá hạn" : "Không quá hạn", qh.length ? "is-xau" : "is-tot") +
                the("chart-line", "Đánh giá tiến độ", soDg.DUNG + "/" + gui.length, "Đúng tiến độ · chậm " + soDg.CHAM + " · rủi ro " + soDg.RUIRO, soDg.CHAM + soDg.RUIRO ? "is-xau" : "is-tot") + "</div>";
            h += "<div class='dax-o3'><section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-tasks' aria-hidden='true'></i>Tỷ lệ hoàn thành theo hạng mục</h3></div><div class='dax-hn'>" +
                (hm.filter(function (x) { return x.KH > 0; }).map(function (x) { var p = luyTat(x.Id) * 100 / x.KH; return "<div><span title='" + E(x.Ten) + "'>" + E(x.Ten) + "</span><i><u class='" + (p > 100.05 ? "is-bad" : p >= 100 ? "is-ok" : p >= 50 ? "" : "is-warn") + "'" + (p > 100.05 ? " title='Vượt khối lượng kế hoạch'" : "") + " style='width:" + Math.min(100, p).toFixed(1) + "%'></u></i><b>" + pt(p, 1) + "</b></div>"; }).join("") || TRONG("Chưa có hạng mục có khối lượng kế hoạch.")) + "</div></section>";
            var g12 = gui.slice(-12), mx = 100;
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-chart-line' aria-hidden='true'></i>Tiến độ theo kỳ báo cáo</h3></div>" + (g12.length ? "<div class='dax-cot' style='height:190px;padding:10px 12px'>" + g12.map(function (b) { var p = Math.min(100, N(b.TienDo)), t = DGIA[b.DanhGia] || DGIA.DUNG; var q = tlDen(b); return "<div title='" + E(tenKy(b) + ": tự đánh giá " + pt(p, 0) + " · " + t[0] + (q == null ? "" : " · khối lượng lũy kế " + pt(q, 0))) + "'><u style='height:" + (p / mx * 100).toFixed(1) + "%;background:" + (t[1] === "ok" ? "var(--color-success,#2e9d5b)" : t[1] === "warn" ? "var(--color-warning,#e0a100)" : "var(--color-danger,#d9534f)") + "'><b>" + pt(p, 0) + "</b></u>" +
                    (q == null ? "" : "<u class='dax-cotkl' style='height:" + Math.min(100, q).toFixed(1) + "%'><b>" + pt(q, 0) + "</b></u>") + "</div>"; }).join("") + "</div><div class='dax-cotnhan' style='padding:0 12px 10px'>" + g12.map(function (b) { return "<span>" + E(b.Loai === "TUAN" && ngayD(b.TuNgay) ? "T" + tuanSo(ngayD(b.TuNgay)) : dm(b.DenNgay)) + "</span>"; }).join("") + "</div>" +
                "<div class='dax-cotchu'><span><i style='background:var(--color-success,#2e9d5b)'></i>Tiến độ tự đánh giá (màu theo đánh giá)</span>" + (tlChung == null ? "" : "<span><i class='dax-cotkl'></i>Khối lượng hoàn thành lũy kế</span>") + "</div>" : TRONG("Chưa có báo cáo đã gửi.")) + "</section>";
            var demMuc = { KC: 0, UT: 0, BT: 0 }; kn.forEach(function (x) { demMuc[mucCua(x.TieuDe).k]++; });
            var demTT = {}; kn.forEach(function (x) { var t = ttKN(x)[0]; demTT[t] = (demTT[t] || 0) + 1; });
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-flag' aria-hidden='true'></i>Phát sinh – kiến nghị (" + kn.length + ")</h3></div><div class='dax-hn'>" +
                (kn.length ? Object.keys(MUC).map(function (k) { return "<div><span>" + MUC[k][0] + "</span><i><u class='is-" + MUC[k][1] + "' style='width:" + (demMuc[k] * 100 / kn.length).toFixed(1) + "%'></u></i><b>" + demMuc[k] + "</b></div>"; }).join("") +
                    Object.keys(demTT).map(function (k) { return "<div><span>" + E(k) + "</span><i><u style='width:" + (demTT[k] * 100 / kn.length).toFixed(1) + "%'></u></i><b>" + demTT[k] + "</b></div>"; }).join("") : TRONG("Chưa có kiến nghị.")) + "</div></section></div>";
            var hmC = hm.filter(function (x) { return gui.some(function (b) { return docKL(b).some(function (z) { return cung(z.Id, x.Id); }); }); });
            h += "<section class='dax-hop'><div class='dax-dau'><h3><i class='fas fa-table' aria-hidden='true'></i>Khối lượng hoàn thành theo kỳ báo cáo</h3></div>" + (gui.length && hmC.length ? "<div class='dax-cuon'><table class='dax-bang'><thead><tr><th>Kỳ báo cáo</th><th class='giua'>Đánh giá</th>" + hmC.map(function (x) { return "<th class='so' title='" + E(x.Ten) + "'>" + E(x.Ten.length > 22 ? x.Ten.slice(0, 21) + "…" : x.Ten) + "<br><small>" + E(x.DVT) + "</small></th>"; }).join("") + "<th class='so'>Tiến độ</th></tr></thead><tbody>" +
                gui.slice().reverse().map(function (b) { var kl = docKL(b), t = DGIA[b.DanhGia]; return "<tr><td class='dax-tdky'>" + E(tenKy(b)) + "</td><td class='giua'>" + (t ? "<span class='dax-chip' data-t='" + t[1] + "'>" + t[0] + "</span>" : "—") + "</td>" + hmC.map(function (x) { var z = kl.filter(function (y) { return cung(y.Id, x.Id); })[0], tay = z && N(z.Ky) && z.Nguon === "TAY"; return "<td class='so" + (tay ? " dax-kltay" : "") + "'" + (z && N(z.Ky) && z.Nguon ? " title='" + E(tay ? "Sửa tay" + (z.TuDong != null ? " — số chấm công: " + nKL(z.TuDong) : "") : "Tự động từ chấm công") + "'" : "") + ">" + (z && N(z.Ky) ? nKL(z.Ky) + (tay ? " <i class='fas fa-pen' aria-hidden='true'></i>" : "") : "") + "</td>"; }).join("") + "<td class='so'>" + (b.TienDo != null ? pt(b.TienDo, 0) : "—") + "</td></tr>"; }).join("") +
                "<tr class='dax-tong'><td>Lũy kế</td><td></td>" + hmC.map(function (x) { return "<td class='so'>" + nKL(luyTat(x.Id)) + "</td>"; }).join("") + "<td></td></tr></tbody></table></div>" : TRONG("Chưa có số liệu khối lượng trong các báo cáo đã gửi.")) + "</section>";
            // 07/12: «Khối lượng thi công dự án» — theo dõi, đánh giá từng dự án: bảng theo công việc (mẫu chung) + tài liệu lưu trữ – số hoá (chỉ khi liên quan)
            $el.html(h); nhungKl($el);
            st.xuat = function () {
                if (!window.sbXuatSo) return bao("Chưa nạp được công cụ xuất Excel.");
                var c = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 120 }; };
                window.sbXuatSo([{ Ten: "Báo cáo dự án", Cot: [c("Kỳ báo cáo", "chu", 200), c("Loại"), c("Người báo cáo", "chu", 160), c("Đánh giá"), c("Tiến độ (%)", "so", 80), c("Kết quả", "chu", 320), c("Khó khăn", "chu", 260), c("Kế hoạch kỳ tiếp", "chu", 260), c("Trạng thái")],
                    Dong: gui.slice().reverse().map(function (b) { return { O: [tenKy(b), (LOAI_BC[b.Loai] || LOAI_BC.TUAN)[0], b.NguoiBaoCao || b.NguoiTao || "", (DGIA[b.DanhGia] || ["—"])[0], N(b.TienDo), b.NoiDung || "", b.KhoKhan || "", b.KeHoachTiep || "", b.NgayXem ? "Đã xem" : "Chờ xem"] }; }) },
                    { Ten: "Khối lượng", Cot: [c("Kỳ báo cáo", "chu", 200)].concat(hmC.map(function (x) { return c(x.Ten + (x.DVT ? " (" + x.DVT + ")" : ""), "so", 120); })),
                        Dong: gui.slice().reverse().map(function (b) { var kl = docKL(b); return { O: [tenKy(b)].concat(hmC.map(function (x) { var z = kl.filter(function (y) { return cung(y.Id, x.Id); })[0]; return z ? N(z.Ky) : 0; })) }; }) },
                    { Ten: "Kiến nghị", Cot: [c("Nội dung", "chu", 280), c("Mức độ"), c("Đề xuất", "chu", 280), c("Người xử lý", "chu", 160), c("Hạn xử lý"), c("Trạng thái")],
                        Dong: kn.map(function (x) { var m = mucCua(x.TieuDe); return { O: [m.ten, MUC[m.k][0], x.NoiDung || "", x.NguoiDuocGiao || "", x.HanXuLy ? dd(x.HanXuLy) : "", ttKN(x)[0]] }; }) }],
                    "BaoCao_" + String(o.ma || "DuAn").replace(/[^\w.-]+/g, "_"), "Báo cáo dự án · " + (o.ten || ""));
            };
        }
        $el.on("click", "[data-bc-che]", function () { giuNhap(); st.che = $(this).data("bc-che"); ve(); })
            .on("click", "[data-bc-xuat]", function () { st.xuat && st.xuat(); })
            .on("click", "[data-bc-loai]", function () { var l = $(this).data("bc-loai"); if (l === st.loai && st.cur.moi) return; st.loai = l; chonKy(kyCua(l)); ve(); })
            .on("change", "[data-bc-ky]", function () { var d = ngayD(this.value); if (!d) return; chonKy(kyCua(st.loai, d)); ve(); })
            .on("click", "[data-bc-moi]", function () { chonKy(kyCua(st.loai)); ve(); })
            .on("click", "[data-bc-id]", function () { var b = st.ds.filter(function (x) { return cung(x.Id, $(this).data("bc-id")); }, this)[0]; if (!b) return; moBC(b); ve(); })
            .on("click", "[data-bc-hetls]", function () { st.hetLs = !st.hetLs; veLs(); })
            .on("click", "[data-bc-hetyk]", function () { giuNhap(); st.hetYk = !st.hetYk; ve(); })
            .on("change", ".dax-dg input", function () { $el.find(".dax-dg label").removeClass("is-chon"); $(this).closest("label").addClass("is-chon"); })
            .on("input", "[data-bc-kl]", function () {
                var id = $(this).data("bc-kl"), v = docSo(this.value), $tr = $(this).closest("tr"), x = hangMuc().filter(function (z) { return cung(z.Id, id); })[0];
                var kk = String(id).toLowerCase(), g = st.ng[kk] || (st.ng[kk] = {}), td = soCC(kk); if (td == null) td = g.TuDong;
                st.kl[kk] = v; g.Nguon = td != null && lam3(v) === lam3(td) && (td || g.Nguon) ? "CC" : (v || g.Nguon ? "TAY" : null); if (td != null) g.TuDong = td;
                $(this).toggleClass("is-tay", g.Nguon === "TAY"); $(this).closest("tr").find("[data-c='mk']").html(dauKL(kk, true)); $el.find(".dax-ccnut").html(nutCC() + "<button type='button' class='btn btn-light border' data-bc-themhm><i class='fas fa-plus mr-1' aria-hidden='true'></i>Thêm hạng mục</button>");
                if (!x) return;
                var lk = luyTruoc(id) + v;
                $tr.find("[data-c='lk']").text(nKL(lk)); $tr.find("[data-c='cl']").text(x.KH ? nKL(Math.max(0, x.KH - lk)) : "—"); $tr.find("[data-c='tl']").html(chipTL(x.KH ? lk * 100 / x.KH : null));
                $el.find("[data-bc-td]").text("Tiến độ ước tính: " + pt(tienDoChung(hangMuc()), 0));
            })
            .on("blur", "[data-bc-kl]", function () { var v = st.kl[String($(this).data("bc-kl")).toLowerCase()]; this.value = v ? nKL(v) : ""; })
            .on("keydown", "[data-bc-kl]", function (e) { if (e.key !== "Enter" && e.key !== "ArrowDown" && e.key !== "ArrowUp") return; e.preventDefault(); var $a = $el.find("[data-bc-kl]"), i = $a.index(this) + (e.key === "ArrowUp" ? -1 : 1); if ($a[i]) $a.eq(i).trigger("focus").trigger("select"); })
            .on("click", "[data-bc-tudong]", function () { var k = $(this).data("bc-tudong"), v = soCC(k); if (v == null) return; giuNhap(); st.kl[k] = v; st.ng[k] = { Nguon: "CC", TuDong: v }; ve(); })
            .on("click", "[data-bc-tudongall]", function () {
                var n = soTay(); if (!n || !window.confirm("Lấy lại số tự động từ chấm công cho " + n + " hạng mục đang sửa tay?\nLịch sử vẫn giữ các lần sửa đã lưu.")) return;
                giuNhap(); Object.keys(st.ng).forEach(function (k) { var v = soCC(k); if (st.ng[k].Nguon === "TAY" && v != null && st.ccMap[k]) { st.kl[k] = v; st.ng[k] = { Nguon: "CC", TuDong: v }; } }); ve();
            })
            .on("click", "[data-bc-capnhatcc]", function () {
                giuNhap(); Object.keys(st.ng).concat(Object.keys(st.ccMap || {})).forEach(function (k) { var g = st.ng[k] || (st.ng[k] = {}), v = soCC(k); if (g.Nguon === "TAY" || v == null) return; if (!v && !g.Nguon) return; st.kl[k] = v; g.Nguon = "CC"; g.TuDong = v; });
                st.ccLech = 0; ve(); bao("Đã cập nhật «Kỳ này» theo chấm công — bấm «Cập nhật báo cáo» để lưu.", "ok");
            })
            .on("click", "[data-bc-lskl]", function () { moLsKL($(this).data("bc-lskl")); })
            .on("click", "[data-bc-ghep]", function () { moGhep($(this).data("bc-ghep")); })
            .on("click", "[data-bc-mokh]", function () { var $t = $("#chiphi-tab"); if (!$t.length) return; $t.trigger("click"); try { $t[0].scrollIntoView({ block: "nearest" }); } catch (e) { } })
            .on("click", "[data-bc-boghep]", function () { boGhep($(this).data("bc-boghep")); })
            .on("click", "[data-bc-themhm]", function () {
                var w = cuaSo("Thêm hạng mục khối lượng", "plus");
                w.$t.css("display", "block").html("<div class='dax-buoc'><div class='dax-o'><div><label for='daxHmTen'>Tên hạng mục <em>*</em></label><input id='daxHmTen' maxlength='200'></div><div class='dax-o c2'><div><label for='daxHmDvt'>ĐVT <em>*</em></label><input id='daxHmDvt' maxlength='30'></div><div><label for='daxHmKh'>Khối lượng kế hoạch</label><input id='daxHmKh' inputmode='decimal'></div></div></div></div>");
                w.$c.html("<button type='button' class='btn btn-light border' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-luu><i class='fas fa-plus mr-1' aria-hidden='true'></i>Thêm</button>");
                w.$c.find("[data-dong]").on("click", w.dong); setTimeout(function () { w.$t.find("#daxHmTen").trigger("focus"); }, 50);
                w.$c.find("[data-luu]").on("click", function () {
                    var ten = $.trim(w.$t.find("#daxHmTen").val() || ""), dvt = $.trim(w.$t.find("#daxHmDvt").val() || "");
                    if (!ten || !dvt) return bao("Nhập tên hạng mục và đơn vị tính.");
                    giuNhap(); st.them.push({ Id: "tu-" + Date.now().toString(36), Ten: ten, DVT: dvt, KH: N(String(w.$t.find("#daxHmKh").val()).replace(/\./g, "").replace(",", ".")), Gt: 0, tu: true });
                    w.dong(); ve();
                });
            })
            .on("click", "[data-bc-luu]", function () { giuNhap(); luu(+$(this).data("bc-luu"), $(this)); })
            .on("click", "[data-bc-in]", function () { inBC(); })
            .on("click", "[data-bc-tep]", function () {
                var mo = function (id) { napSBKT().then(function (K) { K.dinhKem("BCTD", id, "Báo cáo dự án · " + tenKy(st.cur || {}), function (n) { $el.find("[data-bc-sotep]").text("(" + n + " tệp)"); }, "/TienDoDuAn/BctdDinhKem/"); }, function () { bao("Chưa nạp được công cụ đính kèm."); }); };
                if (st.cur.Id) return mo(st.cur.Id);
                if (!suaDuoc()) return;
                giuNhap(); luu(0).then(function (id) { if (id) mo(id); });
            })
            .on("click keydown", "[data-bc-kn]", function (e) { if (e.type === "keydown" && e.key !== "Enter") return; giuNhap(); moKN($(this).data("bc-kn")); })
            .on("click", "[data-bc-knxong]", function () {
                var id = $(this).data("bc-knxong"), kq = prompt("Kết quả xử lý (không bắt buộc):", ""); if (kq === null) return;
                giuNhap(); hdApi("xong", { Id: id, KetQua: kq }).then(function () { bao("Đã đánh dấu đã xử lý.", "ok"); B.xoa("hd"); taiHd(); }, function (m) { bao(m); });
            })
            .on("click", "[data-bc-knxoa]", function () {
                if (!confirm("Xoá phát sinh / kiến nghị này?")) return;
                giuNhap(); hdApi("xoa", { Id: $(this).data("bc-knxoa") }).then(function () { bao("Đã xoá.", "ok"); B.xoa("hd"); taiHd(); }, function (m) { bao(m); });
            })
            .on("click", "[data-bc-guiyk]", function () {
                var nd = $.trim($el.find("[data-bc-yk]").val() || ""), $b = $(this); if (!nd) return bao("Nhập ý kiến chỉ đạo / phản hồi.");
                $b.prop("disabled", true); giuNhap();
                hdApi("luu", { RefType: "DUAN_BAOCAO", RefId: o.duAnId, RefTen: ((o.ma ? o.ma + " · " : "") + (o.ten || "")).slice(0, 900), RefUrl: "/QuanLyDuAn/Index#sbxem=" + o.duAnId + "&tab=baocao", Loai: "GHICHU", TieuDe: "Ý kiến chỉ đạo" + (st.cur && st.cur.Id ? " · " + tenKy(st.cur) : ""), NoiDung: nd })
                    .then(function () { bao("Đã gửi ý kiến.", "ok"); B.xoa("hd"); taiHd(); }, function (m) { $b.prop("disabled", false); bao(m); });
            });
    }

    /* Màn Thống kê dự án (/ThongKeDuAn) → chọn dự án → mở popup Xem dự án đúng tab «Báo cáo» (sessionStorage, không đổi hash #sbxem) */
    /* 06/12/2026 — lời nhắc «Lập báo cáo tuần» giao cho chủ trì: HT_HOATDONG Loai VIEC, RefType riêng 'DUAN_BAOCAO_NHAC'
       (không lẫn vào bảng Phát sinh – Kiến nghị / ô «Vấn đề cần xử lý»). Người được giao thấy ở «Hoạt động của tôi», bấm mở dự án.
       Gửi báo cáo xong → tự đánh dấu xong các lời nhắc đang mở của dự án. */
    var NHAC_BC = "DUAN_BAOCAO_NHAC";
    function dongNhacBC(duAnId, bc, user) {
        var tu = bc && bc.Loai === "TUAN" ? ngayD(bc.TuNgay) : null; if (!tu) return;   // chỉ báo cáo TUẦN mới đóng lời nhắc «Lập báo cáo tuần»
        var td = "Lập báo cáo tuần " + nhanTuan(tu);
        hdApi("danh-sach", { RefType: NHAC_BC, RefId: duAnId }).done(function (ds) {
            (ds || []).filter(function (x) { return x.Loai === "VIEC" && x.TrangThai === 1 && String(x.TieuDe || "").indexOf(td) >= 0 && (!x.NguoiDuocGiaoTk || !user || cung(x.NguoiDuocGiaoTk, user)); })
                .forEach(function (x) { hdApi("xong", { Id: x.Id, KetQua: "Đã gửi báo cáo dự án." }); });
        });
    }
    /* 06/12/2026 — «Báo cáo dự án» ở Thống kê dự án: TỔNG HỢP mọi dự án (ai đã / chưa báo cáo tuần này, báo cáo chưa được xem)
       — dùng lại DS của sp_DUAN_BaoCaoTienDo khi không truyền DuAnId (bảng 1 = dự án + SoBaoCao + BaoCaoCuoi), không SQL mới.
       Bấm một dự án → popup Xem dự án mở thẳng tab «Báo cáo & Thống kê». Không có quyền Tiến độ → chỉ danh sách chọn dự án. */
    function chonBaoCao(opt) {   // opt.loc: lọc mở sẵn (vd "CCCHUA" từ ô Cảnh báo tab Điều hành Trang chủ)
        css(); cssBc(); var w = cuaSo("Báo cáo dự án — tổng hợp", "file-alt");
        var tuan = kyCua("TUAN"), tuTuan = tuan[0], hn = homNay();
        var st = { loc: (opt && opt.loc) || "TATCA", dangLam: true }, ds = [], tomTat = null;
        w.$t.css("display", "block").html(
            "<div data-dax-tq></div>" +
            "<div class='dax-loc' style='padding:0 0 10px'><input type='search' data-tim placeholder='Tìm mã, tên dự án, chủ trì…' aria-label='Tìm dự án' style='flex:1 1 220px;min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px'>" +
            "<label class='mb-0 d-inline-flex align-items-center' style='gap:8px;min-height:41px;white-space:nowrap'><input type='checkbox' data-danglam checked> Chỉ dự án đang thực hiện</label></div>" +
            "<div class='dax-bcthanh' data-dax-locnut role='group' aria-label='Lọc'></div>" +
            "<ul class='dax-ls' data-ds style='padding:0'><li>Đang tải…</li></ul>");
        w.$c.html("<button type='button' class='btn btn-light border' data-nhac style='display:none' title='Giao việc «Lập báo cáo tuần» cho người chủ trì các dự án chưa báo cáo (Hoạt động của tôi)'><i class='fas fa-bell mr-1' aria-hidden='true'></i>Nhắc chủ trì chưa báo cáo <b data-nhac-so></b></button><button type='button' class='btn btn-light border' data-dong>Đóng</button>");
        w.$c.find("[data-dong]").on("click", w.dong);
        // đang lọc «Có người làm, chưa báo cáo» → chỉ nhắc nhóm đó
        function canNhac() { return ds.filter(function (x) { return x.LeaderId && (!st.dangLam || dangLam(x)) && !daTuan(x) && (st.loc !== "CCCHUA" || coCC(x)); }); }
        // 06/12 khuya — có chấm công tuần này (cùng nguồn KLCC) mà chủ trì chưa báo cáo → cần nhắc trước
        function coCC(x) { return !!(x._cc && x._cc.SoNguoi > 0); }
        w.$c.find("[data-nhac]").on("click", function () {
            var dsN = canNhac(), $b = $(this); if (!dsN.length) return;
            var tieuDe = "Lập báo cáo tuần " + nhanTuan(tuTuan), han = new Date(tuTuan); han.setDate(han.getDate() + 6);
            if (!window.confirm("Giao việc «" + tieuDe + "» cho người chủ trì của " + dsN.length + " dự án chưa báo cáo tuần này" + (st.loc === "CCCHUA" ? " (có người chấm công)" : "") + "?\nDự án đã được nhắc tuần này sẽ bỏ qua.")) return;
            $b.prop("disabled", true); var moi = 0, boQua = 0, loi = 0, i = 0;
            function tiep() {
                if (i >= dsN.length) { $b.prop("disabled", false); bao("Đã nhắc " + moi + " dự án" + (boQua ? ", bỏ qua " + boQua + " (đã nhắc tuần này)" : "") + (loi ? ", lỗi " + loi : "") + ".", loi ? "" : "ok"); return; }
                var x = dsN[i++];
                hdApi("danh-sach", { RefType: NHAC_BC, RefId: x.DuAnId }).then(function (cu) {
                    if ((cu || []).some(function (h) { return h.Loai === "VIEC" && h.TrangThai === 1 && String(h.TieuDe || "").indexOf(tieuDe) >= 0; })) { boQua++; return; }
                    return hdApi("luu", { RefType: NHAC_BC, RefId: x.DuAnId, RefTen: ((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "")).slice(0, 900), RefUrl: "/QuanLyDuAn/Index#sbxem=" + x.DuAnId + "&tab=baocao",
                        Loai: "VIEC", TieuDe: tieuDe, NoiDung: "Dự án chưa có báo cáo tuần " + tuanSo(tuTuan) + " (" + dm(tuTuan) + " – " + dd(han) + "). Mở dự án › tab «Báo cáo & Thống kê» để lập và gửi báo cáo.",
                        HanXuLy: iso(han), NguoiDuocGiaoId: x.LeaderId }).then(function () { moi++; });
                }).then(null, function () { loi++; return $.Deferred().resolve(); }).always(tiep);
            }
            tiep();
        });
        // quá ngày kết thúc nhưng tuần này còn người chấm công → vẫn đang thi công (tránh sót dự án trễ hạn)
        function dangLam(x) { var kt = ngayD(x.ThoiGianKetThuc); return !kt || kt >= hn || coCC(x); }
        function daTuan(x) { var c = ngayD(x.BaoCaoCuoi); return !!c && c >= tuTuan; }
        function veNut() {
            var nen = ds.filter(function (x) { return !st.dangLam || dangLam(x); });
            var dem = { TATCA: nen.length, CHUA: nen.filter(function (x) { return !daTuan(x); }).length, DA: nen.filter(daTuan).length, CHOXEM: nen.filter(function (x) { return x._choXem > 0; }).length, CCCHUA: nen.filter(function (x) { return coCC(x) && !daTuan(x); }).length };
            var nut = [["TATCA", "Tất cả"], ["CHUA", "Chưa báo cáo tuần này"], ["CCCHUA", "Có người làm, chưa báo cáo"], ["DA", "Đã báo cáo tuần này"], ["CHOXEM", "Có báo cáo chưa xem"]];
            if (!st.coCC) nut.splice(2, 1);
            w.$t.find("[data-dax-locnut]").html(nut.map(function (n) { return "<button type='button' class='btn " + (st.loc === n[0] ? "btn-primary" : "btn-light border") + "' style='min-height:41px;min-width:max-content' data-loc='" + n[0] + "'>" + n[1] + " <b>(" + dem[n[0]] + ")</b></button>"; }).join(""));
            if (tomTat) w.$t.find("[data-dax-tq]").html("<div class='dax-tkkpi'>" +
                kpi("folder-open", "Dự án " + (st.dangLam ? "đang thực hiện" : "theo dõi"), dem.TATCA, "") +
                kpi("check-circle", "Đã báo cáo tuần " + tuanSo(tuTuan), dem.DA, dem.TATCA ? pt(dem.DA * 100 / dem.TATCA, 0) + " số dự án" : "", "ok") +
                kpi("exclamation-circle", "Chưa báo cáo tuần này", dem.CHUA, dem.CHUA ? (st.coCC && dem.CCCHUA ? dem.CCCHUA + " dự án có người làm tuần này" : "Cần nhắc chủ trì") : "Đã đủ", dem.CHUA ? "bad" : "ok") +
                kpi("eye", "Báo cáo chưa được xem", tomTat.choXem, "Trong 5 tuần gần nhất", tomTat.choXem ? "warn" : "") + "</div>");
        }
        function kpi(icon, nhan, so, phu, t) {
            var mau = t === "ok" ? "var(--color-success,#2e9d5b)" : t === "bad" ? "var(--color-danger,#d9534f)" : t === "warn" ? "var(--color-warning,#e0a100)" : "var(--primary-color)";
            return "<div class='dax-the'><i class='fas fa-" + icon + "' aria-hidden='true' style='color:" + mau + "'></i><div class='dax-tg'><small>" + E(nhan) + "</small><b>" + so + "</b>" + (phu ? "<em>" + E(phu) + "</em>" : "") + "</div></div>";
        }
        function ve() {
            veNut();
            var n = tomTat ? canNhac().length : 0; w.$c.find("[data-nhac]").toggle(n > 0).attr("title", st.loc === "CCCHUA" ? "Giao việc «Lập báo cáo tuần» cho người chủ trì các dự án có người chấm công tuần này mà chưa báo cáo" : "Giao việc «Lập báo cáo tuần» cho người chủ trì các dự án chưa báo cáo (Hoạt động của tôi)").find("[data-nhac-so]").text("(" + n + ")");
            var t = chuan(w.$t.find("[data-tim]").val());
            var loc = ds.filter(function (x) {
                if (st.dangLam && !dangLam(x)) return false;
                if (st.loc === "CHUA" && daTuan(x)) return false;
                if (st.loc === "DA" && !daTuan(x)) return false;
                if (st.loc === "CHOXEM" && !(x._choXem > 0)) return false;
                if (st.loc === "CCCHUA" && (daTuan(x) || !coCC(x))) return false;
                return !t || chuan((x.MaDuAn || "") + " " + (x.TenDuAn || "") + " " + (x.Leader || "")).indexOf(t) >= 0;
            });
            w.$t.find("[data-ds]").html(loc.slice(0, 300).map(function (x) {
                var c = ngayD(x.BaoCaoCuoi), tre = c ? soNgay(c, hn) : null;
                var chip = daTuan(x) ? "<span class='dax-chip' data-t='ok'>Đã báo cáo tuần này</span>"
                    : c ? "<span class='dax-chip' data-t='" + (tre > 14 ? "bad" : "warn") + "'>Báo cáo cuối " + dd(c) + " · " + tre + " ngày</span>"
                    : "<span class='dax-chip' data-t='bad'>Chưa có báo cáo</span>";
                return "<li data-id='" + E(x.DuAnId) + "' role='button' tabindex='0'><div><b>" + (window.SBDuAnAnh ? SBDuAnAnh.html(x.DuAnId, x.MaDuAn, { kieu: "phu", ten: x.TenDuAn }) : "") + (x.MaDuAn ? "<span class='dax-ma'>" + E(x.MaDuAn) + "</span> · " : "") + E(x.TenDuAn) + "</b>" +
                    "<small class='d-flex flex-wrap align-items-center' style='gap:4px 10px;margin-top:4px'>" + chip +
                    (coCC(x) ? "<span class='dax-chip' data-t='info' title='Chấm công lao động tuần này (" + dm(tuTuan) + " – " + dd(hn) + ")" + (x._cc.NgayCuoi ? ", ngày cuối " + dd(ngayD(x._cc.NgayCuoi)) : "") + (N(x._cc.KL) ? ", khối lượng " + n0(x._cc.KL) : "") + "'><i class='fas fa-hard-hat' aria-hidden='true'></i>Tuần này " + x._cc.SoNguoi + " người · " + x._cc.SoNgay + " ngày công</span>" : "") +
                    (x._choXem ? "<span class='dax-chip' data-t='warn'><i class='fas fa-eye-slash' aria-hidden='true'></i>" + x._choXem + " chưa xem</span>" : "") +
                    (x.Leader ? "<span><i class='fas fa-user-tie mr-1' aria-hidden='true'></i>" + E(x.Leader) + "</span>" : "") +
                    (x.SoBaoCao ? "<span>" + x.SoBaoCao + " báo cáo</span>" : "") +
                    (x.TienDo != null && x.TienDo !== "" ? "<span>Tiến độ " + pt(x.TienDo, 0) + "</span>" : "") + "</small></div>" + (window.SBChamNhanh && SBChamNhanh.qrNho ? SBChamNhanh.qrNho(x.DuAnId) : "") + "<i class='fas fa-chevron-right' aria-hidden='true' style='margin-top:4px;color:var(--text-muted, #adb5bd)'></i></li>";
            }).join("") || "<li><div>Không có dự án phù hợp.</div></li>");
        }
        function moDa(id) { try { sessionStorage.setItem("sbDaXemTab", "baocao|" + String(id).toLowerCase()); } catch (e) { } location.href = "/QuanLyDuAn/Index#sbxem=" + id; }
        var tu5 = new Date(tuTuan); tu5.setDate(tu5.getDate() - 28);
        bctd("DS", { TuNgay: iso(tu5), CCTuNgay: iso(tuTuan), CCDenNgay: iso(hn) }).done(function (B) {
            var bc = (B && B[0]) || [], da = (B && B[1]) || [], dem = {}, cx = 0, cc = {};
            bc.forEach(function (b) { if (b.TrangThai === 1 && !b.NgayXem) { var k = String(b.DuAnId).toLowerCase(); dem[k] = (dem[k] || 0) + 1; cx++; } });
            // bảng 3 (SP bản 06/12 khuya): chấm công từng dự án trong tuần — SP cũ không trả thì ẩn nút lọc / chip
            st.coCC = !!(B && B.length > 2);
            ((B && B[2]) || []).forEach(function (c) { cc[String(c.DuAnId).toLowerCase()] = c; });
            ds = da.map(function (x) { var k = String(x.DuAnId).toLowerCase(); x._choXem = dem[k] || 0; x._cc = cc[k] || null; return x; });
            // chưa báo cáo tuần này lên trước (có người làm tuần này trước), rồi theo báo cáo cuối cũ nhất
            ds.sort(function (a, b) { var da1 = daTuan(a) ? 1 : 0, db1 = daTuan(b) ? 1 : 0; if (da1 !== db1) return da1 - db1; if (!da1) { var ka = coCC(a) ? 0 : 1, kb = coCC(b) ? 0 : 1; if (ka !== kb) return ka - kb; } var ca = ngayD(a.BaoCaoCuoi), cb = ngayD(b.BaoCaoCuoi); return (ca ? ca.getTime() : 0) - (cb ? cb.getTime() : 0); });
            tomTat = { choXem: cx }; ve();
        }).fail(function (m) {
            // không có quyền Tiến độ dự án → chỉ chọn dự án (vẫn mở được popup Xem dự án)
            w.$t.find("[data-dax-tq]").html("<p class='small text-muted mb-2'><i class='fas fa-info-circle mr-1' aria-hidden='true'></i>" + E(m) + "</p>");
            w.$t.find("[data-dax-locnut]").hide(); w.$t.find("[data-danglam]").closest("label").hide();
            $.ajax({ url: "/QuanLyDuAn/GetAllComboBox", type: "GET", dataType: "json", global: false }).done(function (r) {
                ds = (r || []).map(function (x) { var t = String(x.Text || x.text || "").trim(); return { DuAnId: x.Value || x.value, TenDuAn: t }; }).filter(function (x) { return x.DuAnId; });
                st.dangLam = false; tomTat = null; ve(); w.$t.find("[data-dax-locnut]").hide();
            }).fail(function () { w.$t.find("[data-ds]").html("<li><div>Không đọc được danh sách dự án.</div></li>"); });
        });
        w.$t.on("input", "[data-tim]", ve)
            .on("change", "[data-danglam]", function () { st.dangLam = this.checked; ve(); })
            .on("click", "[data-loc]", function () { st.loc = $(this).data("loc"); ve(); })
            .on("click", "li[data-id]", function () { moDa($(this).data("id")); })
            .on("keydown", "li[data-id]", function (e) { if (e.key === "Enter") moDa($(this).data("id")); });
        setTimeout(function () { w.$t.find("[data-tim]").trigger("focus"); }, 50);
    }

    /* ================= KHỞI TẠO ================= */
    var BO = {};
    /* ---------------- 07/12/2026 — KHỐI LƯỢNG THI CÔNG DỰ ÁN (bảng tổng hợp khối lượng + nhu cầu số hoá theo địa bàn, thiết kế như hình Drive) ----------------
       Chủ dự án: «màn hình này là tổng hợp theo sản lượng dự án» → chuyển về nhóm «Chấm công – Sản lượng dự án» (không còn ở tab Hồ sơ);
       «thay "Khối lượng tài liệu" thành "Khối lượng thi công dự án"». Mở: SBDaXem.khoiLuong({ duAnId, ten, ma, dsDuAn: [{Id, Ten}] }).
       Còn lại (m) = Kiểm tra mới nhất − Hồ sơ loại (= Vĩnh viễn + Có thời hạn); hộp = số hộp đếm thực (nếu nhập) hoặc mét × «số hộp / mét».
       Dự kiến số hoá = tỷ lệ số hoá × tổng «Có thời hạn». Lưu = chụp trạng thái trước vào lịch sử → phục hồi theo lần (KL-LS / KL-PHUCHOI).
       Quyền dùng chung: Xem / Cập nhật «Chấm công sản lượng» HOẶC «Hồ sơ dự án» / «Theo dõi dự án» (BE kiểm thật). */
    var KLT_COT = [["PhuLucDieuChinh", "Phụ lục điều chỉnh"], ["KiemTraTruoc", "Kiểm tra trước đây"], ["KiemTraMoi", "Kiểm tra mới nhất"], ["VinhVien", "Vĩnh viễn", "VinhVienHop"], ["CoThoiHan", "Có thời hạn", "CoThoiHanHop"], ["HoSoLoai", "Hồ sơ loại"]];
    var KLT_TEN = "Khối lượng thi công dự án";
    function cssKlt() {
        if (document.getElementById("sbDaXemKltCss")) return;
        $("<style id='sbDaXemKltCss'>").text([
            ".klt-cs .dax-cs{width:min(1240px,100%)}.klt-cs .dax-csthan{display:block!important}",
            ".klt-chon{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin:0 0 12px}.klt-chon select{flex:1 1 280px;max-width:520px;min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px;background:var(--bg-card, #fff)}",
            ".klt-tieude{text-align:center;font-weight:700;font-size:16px;letter-spacing:.2px;color:var(--primary-color);margin:4px 0 2px}.klt-phu{text-align:center;color:var(--text-muted, #6c757d);font-size:13px;margin:0 0 12px}",
            ".klt-bang{width:100%;border-collapse:collapse;font-size:13px;min-width:980px}.klt-bang th,.klt-bang td{border:1px solid var(--border-color-second, #d5dbe3);padding:6px 8px;vertical-align:middle}",
            ".klt-bang thead th{background:var(--primary-color);color:#fff;text-align:center;font-weight:600;line-height:1.3}",
            ".klt-bang td.so{text-align:right;white-space:nowrap}.klt-bang td.so small{display:block;color:var(--text-muted, #6c757d);font-size:12px}.klt-bang td.giua{text-align:center}",
            ".klt-bang tr.klt-tong td{font-weight:700;background:var(--primary-color-soft,#eef3f9)}.klt-bang tr.klt-tl td{color:var(--primary-color);font-weight:600;background:var(--bg-body, #fafbfd)}",
            ".klt-bang tr.klt-dk td{background:var(--color-warning-bg, #fff8e6);font-weight:600}.klt-bang tr.klt-dk td.so b{color:var(--color-warning-text,#8a5a00)}",
            ".klt-bang td.klt-con{background:rgba(46,157,91,.06)}.klt-bang td.dax-am{color:var(--color-danger,#d9534f)}",
            ".klt-bang input{display:block;width:100%;min-width:78px;min-height:36px;border:1px solid var(--border-color-second, #ced4da);border-radius:6px;padding:3px 6px;text-align:right;font-size:13px;background:var(--bg-card, #fff)}",
            ".klt-bang input.ten{text-align:left;min-width:150px}.klt-bang input.hop{margin-top:4px;min-height:32px;font-size:12px}",
            ".klt-duoi{display:grid;grid-template-columns:minmax(0,1.1fr) minmax(0,1fr) minmax(0,1fr);gap:12px;margin-top:14px}",
            ".klt-kpi{display:grid;grid-template-columns:1fr;gap:10px}.klt-kpi>div{border:1px solid rgba(0,0,0,.08);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;background:var(--bg-card, #fff);display:flex;gap:12px;align-items:center}",
            ".klt-kpi i{font-size:22px;color:var(--primary-color);width:28px;text-align:center}.klt-kpi small{display:block;color:var(--text-muted, #6c757d);font-size:12px}.klt-kpi b{font-size:20px;line-height:1.25}.klt-kpi em{font-style:normal;font-size:12px;color:var(--text-muted, #6c757d);display:block}",
            ".klt-gc ul{margin:0;padding:10px 12px 10px 28px;font-size:13px}.klt-gc li{margin:0 0 6px}.klt-gc textarea{width:100%;min-height:150px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:8px 10px;font-size:13px}",
            ".klt-ch{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:0 12px 10px}.klt-ch label{display:flex;flex-direction:column;gap:4px;font-size:12.5px;font-weight:600;margin:0}.klt-ch input{min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px;text-align:right}",
            ".klt-ls li{display:flex;gap:10px;align-items:center;padding:8px 0;border-bottom:1px solid rgba(0,0,0,.06)}.klt-ls li div{flex:1;min-width:0}.klt-ls li small{display:block;color:var(--text-muted, #6c757d)}.klt-ls .btn{min-height:41px;min-width:max-content}",
            ".klt-nhung .klt-chan{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:8px;margin-top:12px}.klt-nhung .klt-chan .btn{min-height:41px;min-width:max-content}.klt-nhung .klt-chan:empty{display:none}",
            "@media (max-width:991.98px){.klt-duoi{grid-template-columns:minmax(0,1fr)}}"
        ].join("")).appendTo("head");
    }
    function khoiLuong(o) {
        o = o || {}; css(); cssHs(); cssKlt();
        // 07/12: chủ dự án «gắn vào tab liên quan đến theo dõi đánh giá từng dự án», «không mở cửa sổ hay trang riêng», bỏ nút gạt mẫu
        // → o.el = khung trong Xem dự án › «Báo cáo & Thống kê» › Thống kê; o.mau cố định ('cv' mẫu chung · 'tl' tài liệu lưu trữ, chỉ khi dự án liên quan)
        var w = o.el ? (function () { var $m = $(o.el).off().addClass("klt-nhung").html("<div class='klt-than'></div><div class='klt-chan'></div>"); return { $m: $m, $t: $m.find(".klt-than"), $c: $m.find(".klt-chan"), dong: function () { } }; })()
            : cuaSo(KLT_TEN, "layer-group");
        if (!o.el) w.$m.addClass("klt-cs");
        var st = { duAnId: o.duAnId || "", ten: o.ten || "", ma: o.ma || "", sua: false, coQuyen: false, ban: false, kl: [], ch: { HopMoiMet: 10, TyLeSoHoa: 80, GhiChu: "" },
            mau: o.mau || "cv", xem: "tong", cv: [], coKh: false, tien: false, nhung: !!o.el };   // mau: cv = mẫu chung theo công việc · tl = tài liệu lưu trữ – số hoá
        var so2 = function (v) { return N(v).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); };
        var so0 = function (v) { return Math.round(N(v)).toLocaleString("vi-VN"); };
        function hopM() { return N(st.ch.HopMoiMet) || 10; }
        function hopCua(r, c) { return r[c[2]] != null && r[c[2]] !== "" ? N(r[c[2]]) : Math.round(N(r[c[0]]) * hopM()); }
        function conLai(r) { return N(r.KiemTraMoi) - N(r.HoSoLoai); }
        function conHop(r) { return hopCua(r, KLT_COT[3]) + hopCua(r, KLT_COT[4]); }
        function tong(f) { return st.kl.reduce(function (a, r) { return a + f(r); }, 0); }
        function dsDuAn() {
            var l = o.dsDuAn || [];
            if (!l.length) return "";
            return "<div class='klt-chon'><label class='mb-0' for='kltDuAn' style='font-weight:600'>Dự án</label><select id='kltDuAn' data-klt-duan><option value=''>— Chọn dự án —</option>" +
                l.map(function (d) { return "<option value='" + E(d.Id) + "'" + (String(d.Id).toLowerCase() === String(st.duAnId).toLowerCase() ? " selected" : "") + ">" + E(d.Ten) + "</option>"; }).join("") + "</select></div>";
        }
        var RE_TL = /chỉnh lý|chinh ly|số hoá|số hóa|so hoa|lưu trữ|luu tru|\bcly|clsh/i;   // dự án liên quan tài liệu lưu trữ – số hoá
        function gatMau() {
            if (st.nhung) return "";   // 07/12: «bỏ» nút gạt — trong Xem dự án mỗi mẫu là một khối riêng
            return "<div class='klt-chon' style='justify-content:center'><div class='dax-gat' role='group' aria-label='Mẫu thống kê'>" +
                "<button type='button' data-klt-mau='cv' aria-pressed='" + (st.mau === "cv") + "'><i class='fas fa-tasks mr-1' aria-hidden='true'></i>Theo công việc (mẫu chung)</button>" +
                "<button type='button' data-klt-mau='tl' aria-pressed='" + (st.mau === "tl") + "'><i class='fas fa-archive mr-1' aria-hidden='true'></i>Tài liệu lưu trữ – số hoá</button></div></div>";
        }
        /* ---- 07/12 MẪU CHUNG theo công việc (CongViecController): tự chia nhóm theo bản chất (cách quy đổi / loại chấm công) và ĐƠN VỊ đo.
           Tổng khối lượng = khối lượng chấm công hiện có (KL-CV) · Khối lượng dự kiến = kế hoạch ban đầu (khcp-cv KhoiLuongKH / ThanhTienKH)
           · Còn lại = dự kiến − tổng (so với kế hoạch). Bảng tài liệu lưu trữ – số hoá (mét / hộp) chỉ là MỘT mẫu cụ thể. ---- */
        var CV_NHOM = { SL: [1, "Sản lượng"], GIO: [2, "Theo giờ công"], KHOAN: [3, "Khoán / tỷ lệ"], CP: [4, "Chi phí theo công việc"] };
        function nhomCv(r) {
            var c = String(r.Cach || "").toUpperCase();
            if (c === "CHIPHI" || N(r.LoaiChamCongId) === 2 || /^cp-/i.test(String(r.Ma || "").trim())) return "CP";
            if (c === "GIO") return "GIO";
            if (["GOI", "KY", "KHOANDUAN", "BACTHANG", "TYLE"].indexOf(c) >= 0) return "KHOAN";
            return "SL";
        }
        function napCv() {
            var pTh = hstd("hstd-doc", "KL-CV", { DuAnId: st.duAnId }),
                pKh = $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/khcp-cv", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ DuAnId: st.duAnId }), dataType: "json", global: false })
                    .then(function (r) { return r && r.Success ? (r.Result || {}) : null; }, function () { return $.Deferred().resolve(null).promise(); });
            var pQ = $.ajax({ url: "/TheoDoiDuAn/HstdQuyen", cache: false, global: false, dataType: "json" }).then(null, function () { return $.Deferred().resolve(null).promise(); });
            return $.when(pTh, pKh, pQ).then(function (b, kh, q) {
                st.tien = !!(q && q.Data && q.Data.Tien); st.coQuyen = !!(q && q.Data && q.Data.Sua);
                var m = {}, ds = [];
                function lay(id) { id = String(id || "").toLowerCase(); if (!m[id]) { m[id] = { id: id, kh: null, khTien: null, khGio: null, tong: 0, gio: 0, tien: 0, nguoi: 0, ngay: 0, thang: {}, dia: {} }; ds.push(m[id]); } return m[id]; }
                (b[0] || []).forEach(function (r) { var x = lay(r.CongViecId); $.extend(x, { ma: r.Ma, ten: r.TenGoi, dvt: r.DVT, loai: r.LoaiChamCongId, cach: r.Cach, tong: N(r.KhoiLuong), gio: N(r.GioCong), tien: N(r.ThanhTien), nguoi: N(r.SoNguoi), ngay: N(r.SoNgay), tu: r.TuNgay, den: r.DenNgay }); });
                (b[1] || []).forEach(function (r) { var x = lay(r.CongViecId); x.thang[r.Thang] = r; });
                (b[2] || []).forEach(function (r) { var x = lay(r.CongViecId); x.dia[r.DiaBan] = r; });
                st.coKh = !!kh;
                ((kh && kh.Dong) || []).forEach(function (r) {
                    if (!r.CongViecId) return; var x = lay(r.CongViecId);
                    if (!x.ten) $.extend(x, { ma: r.MaCongViec, ten: r.TenCongViec, dvt: r.DonViCongViec, loai: /^cp-/i.test(String(r.MaCongViec || "")) ? 2 : 1 });
                    x.kh = N(x.kh) + N(r.KhoiLuongKH); x.khTien = N(x.khTien) + N(r.ThanhTienKH); x.khGio = N(x.khGio) + N(r.SoCongKH) * 8;
                });
                ds.forEach(function (x) { x.nhom = nhomCv({ Cach: x.cach, LoaiChamCongId: x.loai, Ma: x.ma }); });
                st.cv = ds.filter(function (x) { return x.ten; });
            });
        }
        // thước đo theo bản chất: sản lượng → khối lượng (đơn vị công việc) · giờ → giờ công · khoán / chi phí → đồng
        function doCv(x) {
            if (x.nhom === "GIO") return { dv: "giờ", kh: st.coKh && x.khGio ? x.khGio : null, tong: x.gio, f: function (r) { return N(r.GioCong); } };
            if (x.nhom === "KHOAN" || x.nhom === "CP") return { dv: "đồng", kh: st.coKh && x.khTien ? x.khTien : null, tong: x.tien, f: function (r) { return N(r.ThanhTien); } };
            return { dv: x.dvt || "đv", kh: st.coKh && x.kh ? x.kh : null, tong: x.tong, f: function (r) { return N(r.KhoiLuong); } };
        }
        function soCv(v, dv) { return v == null ? "—" : N(v).toLocaleString("vi-VN", { maximumFractionDigits: dv === "đồng" ? 0 : 2 }); }
        function veCv() {
            var nhan = { tong: "Tổng hợp", thang: "Theo tháng", dia: "Theo địa bàn" }, thangs = {}, dias = {};
            st.cv.forEach(function (x) { Object.keys(x.thang).forEach(function (k) { thangs[k] = 1; }); Object.keys(x.dia).forEach(function (k) { dias[k] = 1; }); });
            var coDia = Object.keys(dias).some(function (k) { return k !== "Chưa ghi địa bàn"; }); if (!coDia && st.xem === "dia") st.xem = "tong";
            var cot = st.xem === "thang" ? Object.keys(thangs).sort() : st.xem === "dia" ? Object.keys(dias).sort() : [];
            var h = dsDuAn() + gatMau() + "<div class='klt-tieude'>BẢNG TỔNG HỢP KHỐI LƯỢNG THI CÔNG DỰ ÁN</div><div class='klt-phu'>" + E((st.ma ? st.ma + " — " : "") + st.ten) +
                " · tổng khối lượng = chấm công hiện có · dự kiến = kế hoạch ban đầu · còn lại = so với kế hoạch</div>" +
                "<div class='klt-chon' style='justify-content:center'><div class='dax-gat' role='group' aria-label='Thống kê'>" + ["tong", "thang"].concat(coDia ? ["dia"] : []).map(function (k) { return "<button type='button' data-klt-xem='" + k + "' aria-pressed='" + (st.xem === k) + "'>" + nhan[k] + "</button>"; }).join("") + "</div></div>" +
                (st.coKh ? "" : "<div class='dax-bcdang' style='margin:0 0 10px'><i class='fas fa-info-circle' aria-hidden='true'></i>Không đọc được kế hoạch chi phí (cần quyền xem Chi phí dự án) — chưa so được với kế hoạch.</div>");
            if (!st.cv.length) { w.$t.html(h + TRONG("Dự án chưa có công việc trong kế hoạch hoặc chấm công.", "layer-group")); veChan(); return; }
            // nhóm theo bản chất + đơn vị đo → cộng được trong nhóm
            var nhom = {}, thuTu = [];
            st.cv.forEach(function (x) { var d = doCv(x), k = x.nhom + "|" + String(d.dv).toLowerCase(); if (!nhom[k]) { nhom[k] = { k: k, n: x.nhom, dv: d.dv, ds: [] }; thuTu.push(nhom[k]); } nhom[k].ds.push(x); });
            thuTu.sort(function (a, b) { return CV_NHOM[a.n][0] - CV_NHOM[b.n][0] || String(a.dv).localeCompare(String(b.dv), "vi"); });
            var tong = st.xem === "tong", soCot = tong ? (st.tien ? 10 : 9) : cot.length + 4, stt = 0, tienTong = 0, tienKh = 0, gioTong = 0;
            h += "<div class='dax-cuon'><table class='klt-bang'><thead><tr><th style='width:48px'>STT</th><th style='min-width:220px'>Công việc</th><th>Đơn vị</th>" +
                (tong ? "<th>Khối lượng dự kiến<br><small>(kế hoạch ban đầu)</small></th><th>Tổng khối lượng<br><small>(chấm công hiện có)</small></th><th>Còn lại<br><small>(so với kế hoạch)</small></th><th>% hoàn thành</th><th>Giờ công</th><th>Số người</th>" + (st.tien ? "<th>Thành tiền (đ)</th>" : "")
                    : cot.map(function (c) { return "<th>" + E(st.xem === "thang" ? "T" + c.slice(5).replace(/^0/, "") + "/" + c.slice(0, 4) : c) + "</th>"; }).join("") + "<th>Tổng</th>") + "</tr></thead><tbody>";
            thuTu.forEach(function (g) {
                var sKh = 0, coKh = false, sTk = 0, sTong = 0, sGio = 0, sTien = 0, sCot = {};
                h += "<tr class='klt-tl'><td colspan='" + soCot + "' style='text-align:left'>" + CV_NHOM[g.n][1] + " · " + E(g.dv) + "</td></tr>";
                g.ds.forEach(function (x) {
                    var d = doCv(x), con = d.kh != null ? d.kh - d.tong : null, pc = d.kh ? d.tong * 100 / d.kh : null;
                    stt++; if (d.kh != null) { coKh = true; sKh += d.kh; sTk += d.tong; } sTong += d.tong; sGio += x.gio; sTien += x.tien; tienTong += x.tien; tienKh += N(x.khTien); gioTong += x.gio;
                    h += "<tr><td class='giua'>" + stt + "</td><td>" + E(x.ten) + (x.cach ? " <small class='text-muted'>(" + E(x.cach) + ")</small>" : "") + "</td><td class='giua'>" + E(d.dv) + "</td>";
                    if (tong) h += "<td class='so'>" + soCv(d.kh, d.dv) + "</td><td class='so'><b>" + soCv(d.tong, d.dv) + "</b></td><td class='so klt-con" + (con != null && con < 0 ? " dax-am" : "") + "'>" + soCv(con, d.dv) + "</td>" +
                        "<td class='so'>" + (pc == null ? "—" : pt(pc)) + "</td><td class='so'>" + soCv(x.gio) + "</td><td class='so'>" + (x.nguoi || "—") + "</td>" + (st.tien ? "<td class='so'>" + soCv(x.tien, "đồng") + "</td>" : "");
                    else { cot.forEach(function (c) { var r = (st.xem === "thang" ? x.thang : x.dia)[c], v = r ? d.f(r) : 0; sCot[c] = N(sCot[c]) + v; h += "<td class='so'>" + (v ? soCv(v, d.dv) : "") + "</td>"; }); h += "<td class='so'><b>" + soCv(d.tong, d.dv) + "</b></td>"; }
                    h += "</tr>";
                });
                var con = coKh ? sKh - sTk : null;   // còn lại / % chỉ trên việc có kế hoạch
                h += "<tr class='klt-tong'><td colspan='3' class='giua'>Cộng " + E(g.dv) + "</td>" + (tong ? "<td class='so'>" + (coKh ? soCv(sKh, g.dv) : "—") + "</td><td class='so'>" + soCv(sTong, g.dv) + "</td><td class='so" + (con != null && con < 0 ? " dax-am" : "") + "'>" + soCv(con, g.dv) + "</td><td class='so'>" + (coKh && sKh ? pt(sTk * 100 / sKh) : "—") + "</td><td class='so'>" + soCv(sGio) + "</td><td></td>" + (st.tien ? "<td class='so'>" + soCv(sTien, "đồng") + "</td>" : "")
                    : cot.map(function (c) { return "<td class='so'>" + soCv(sCot[c], g.dv) + "</td>"; }).join("") + "<td class='so'>" + soCv(sTong, g.dv) + "</td>") + "</tr>";
            });
            h += "</tbody></table></div>";
            // 07/12: «nếu có nhiều loại đơn vị tính thì thống kê ra hết» — mỗi đơn vị tính một dòng (gộp mọi nhóm cùng đơn vị)
            var dvt = {}, dvtTT = [];
            st.cv.forEach(function (x) { var d = doCv(x), k = String(d.dv).trim().toLowerCase(); if (!dvt[k]) { dvt[k] = { dv: d.dv, kh: 0, coKh: false, tong: 0, tk: 0, n: 0 }; dvtTT.push(dvt[k]); } var u = dvt[k]; u.n++; u.tong += d.tong; if (d.kh != null) { u.coKh = true; u.kh += d.kh; u.tk += d.tong; } });
            h += "<section class='dax-hop' style='margin:14px 0 0'><div class='dax-dau'><h3><i class='fas fa-ruler-combined' aria-hidden='true'></i>Thống kê theo đơn vị tính<small>" + dvtTT.length + " đơn vị</small></h3></div><div class='dax-cuon'><table class='klt-bang' style='min-width:640px'><thead><tr><th>Đơn vị tính</th><th>Số công việc</th><th>Khối lượng dự kiến<br><small>(kế hoạch ban đầu)</small></th><th>Tổng khối lượng<br><small>(chấm công hiện có)</small></th><th>Còn lại<br><small>(so với kế hoạch)</small></th><th>% hoàn thành</th></tr></thead><tbody>" +
                dvtTT.map(function (u) { var con = u.coKh ? u.kh - u.tk : null; return "<tr><td><b>" + E(u.dv) + "</b></td><td class='so'>" + u.n + "</td><td class='so'>" + (u.coKh ? soCv(u.kh, u.dv) : "—") + "</td><td class='so'><b>" + soCv(u.tong, u.dv) + "</b></td><td class='so klt-con" + (con != null && con < 0 ? " dax-am" : "") + "'>" + soCv(con, u.dv) + "</td><td class='so'>" + (u.coKh && u.kh ? pt(u.tk * 100 / u.kh) : "—") + "</td></tr>"; }).join("") +
                "</tbody></table></div></section>";
            var theTien = tienKh ? pt(tienTong * 100 / tienKh) : "—";
            h += "<div class='klt-duoi'><div class='klt-kpi'>" +
                "<div><i class='fas fa-tasks' aria-hidden='true'></i><span><small>Công việc</small><b>" + st.cv.length + "</b><em>" + thuTu.length + " nhóm theo bản chất / đơn vị</em></span></div>" +
                "<div><i class='fas fa-clock' aria-hidden='true'></i><span><small>Giờ công chấm công</small><b>" + soCv(gioTong) + "</b><em>≈ " + soCv(gioTong / 8) + " công</em></span></div>" +
                (st.tien ? "<div><i class='fas fa-coins' aria-hidden='true'></i><span><small>Thành tiền chấm công / kế hoạch</small><b>" + theTien + "</b><em>" + soCv(tienTong, "đồng") + " / " + (st.coKh ? soCv(tienKh, "đồng") : "—") + " đ</em></span></div>"
                    : "<div><i class='fas fa-users' aria-hidden='true'></i><span><small>Người tham gia (theo từng công việc)</small><b>" + st.cv.reduce(function (a2, x) { return a2 + x.nguoi; }, 0) + "</b><em>tiền công ẩn — cần quyền xem chấm công / chi phí dự án</em></span></div>") + "</div>" +
                "<section class='dax-hop' style='margin:0'><div class='dax-dau'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i>Cơ cấu thành tiền theo nhóm</h3></div><div style='padding:10px 12px'>" +
                (tienTong > 0 && st.tien ? (function () { var p = thuTu.map(function (g) { return { t: CV_NHOM[g.n][1] + " · " + g.dv, v: g.ds.reduce(function (a, x) { return a + x.tien; }, 0) }; }).filter(function (x) { return x.v > 0; });
                    return "<div class='dax-tron'>" + donut(p, tienTong, trd(tienTong), "triệu đồng") + "<ul>" + p.map(function (x, i) { return "<li><i style='background:" + MAU[i % MAU.length] + "'></i><span title='" + E(x.t) + "'>" + E(x.t) + "</span><b>" + trd(x.v) + "</b><em>" + pt(x.v * 100 / tienTong) + "</em></li>"; }).join("") + "</ul></div>"; })()
                    : TRONG(st.tien ? "Chưa có thành tiền chấm công" : "Cần quyền xem chấm công / chi phí dự án để xem cơ cấu tiền công", "chart-pie")) + "</div></section>" +
                "<section class='dax-hop klt-gc' style='margin:0'><div class='dax-dau'><h3><i class='fas fa-sticky-note' aria-hidden='true'></i>Ghi chú</h3></div><ul>" +
                "<li>Tổng khối lượng = khối lượng chấm công hiện có (Chấm công sản lượng, gồm OT).</li><li>Khối lượng dự kiến = kế hoạch ban đầu theo công việc (Kế hoạch chi phí dự án).</li>" +
                "<li>Còn lại = dự kiến − tổng khối lượng (âm = vượt kế hoạch); dòng cộng chỉ so các công việc có kế hoạch.</li><li>Đơn vị theo danh mục Công việc: sản lượng đo theo đơn vị công việc, theo giờ đo bằng giờ công, khoán / chi phí đo bằng đồng.</li></ul></section></div>";
            w.$t.html(h); veChan();
        }
        function nap() {
            st.sua = false; st.ban = false;
            if (!st.duAnId) { w.$t.html(dsDuAn() + gatMau() + TRONG("Chọn dự án để xem " + KLT_TEN.toLowerCase() + ".", "layer-group")); veChan(); return; }
            w.$t.html(dsDuAn() + gatMau() + DANG("Đang đọc khối lượng…")); veChan();
            if (st.mau === "cv") { napCv().done(veCv).fail(function (e) { w.$t.html(dsDuAn() + gatMau() + TRONG(e, "exclamation-circle")); veChan(); }); return; }
            $.when(hstd("hstd-doc", "DS", { DuAnId: st.duAnId }), $.ajax({ url: "/TheoDoiDuAn/HstdQuyen", cache: false, global: false, dataType: "json" }).then(null, function () { return $.Deferred().resolve(null).promise(); }))
                .done(function (b, q) {
                    st.coQuyen = !!(q && q.Data && q.Data.Sua);
                    st.kl = (b[2] || []).map(function (x) { return $.extend({}, x); });
                    // 07/12: «ko liên quan thì bỏ đi» — khối tài liệu lưu trữ chỉ hiện khi dự án liên quan hoặc đã có số liệu
                    // 07/12: «bỏ luôn này nếu không có phân theo địa bàn» — chưa có dòng địa bàn thì ẩn (trừ khi người có quyền bấm «Nhập theo địa bàn»)
                    if (st.nhung && !st.kl.length && !o.moNhap) { w.$m.closest("[data-kltc-khung]").addClass("d-none"); return; }
                    if (o.moNhap && st.coQuyen && !st.kl.length) { st.sua = true; st.kl.push({ DiaBan: "" }); }
                    w.$m.closest("[data-kltc-khung]").removeClass("d-none");
                    st.ch = $.extend({ HopMoiMet: 10, TyLeSoHoa: 80, GhiChu: "" }, (b[3] || [])[0] || {});
                    ve();
                }).fail(function (e) { w.$t.html(dsDuAn() + TRONG(e, "exclamation-circle")); veChan(); });
        }
        function oSo(r, i, c) {
            if (st.sua) return "<td class='so'><input inputmode='decimal' data-r='" + i + "' data-c='" + c[0] + "' value='" + (r[c[0]] == null || r[c[0]] === "" ? "" : String(N(r[c[0]])).replace(".", ",")) + "' aria-label='" + E(c[1]) + " (m)'>" +
                (c[2] ? "<input class='hop' inputmode='numeric' data-r='" + i + "' data-c='" + c[2] + "' value='" + (r[c[2]] == null || r[c[2]] === "" ? "" : N(r[c[2]])) + "' placeholder='≈ " + so0(N(r[c[0]]) * hopM()) + " hộp' aria-label='" + E(c[1]) + " (hộp)' title='Số hộp đếm thực — để trống = mét × số hộp / mét'>" : "") + "</td>";
            return "<td class='so'>" + so2(r[c[0]]) + " m" + (c[2] ? "<small>(" + so0(hopCua(r, c)) + " hộp)</small>" : "") + "</td>";
        }
        function ve() {
            var t = {}; KLT_COT.forEach(function (c) { t[c[0]] = tong(function (r) { return N(r[c[0]]); }); if (c[2]) t[c[2]] = tong(function (r) { return hopCua(r, c); }); });
            var tCon = tong(conLai), tConHop = tong(conHop), ktm = t.KiemTraMoi, tl = function (v) { return ktm > 0 ? pt(v * 100 / ktm, 2) : "—"; };
            var duKien = N(st.ch.TyLeSoHoa) / 100 * t.CoThoiHan, ten = (st.ma ? st.ma + " — " : "") + st.ten;
            var h = dsDuAn() + gatMau() + "<div class='klt-tieude'>BẢNG TỔNG HỢP KHỐI LƯỢNG TÀI LIỆU LƯU TRỮ VÀ NHU CẦU SỐ HÓA</div>" +
                "<div class='klt-phu'>" + (ten ? E(ten) + " · " : "") + "đơn vị: mét giá (m) · hộp" + (st.sua ? " · đang sửa — Ctrl+S để lưu" : "") + "</div>";
            if (!st.kl.length && !st.sua) h += TRONG(st.coQuyen ? "Chưa có số liệu. Bấm «Sửa» rồi «Thêm địa bàn» để nhập." : "Chưa có số liệu khối lượng thi công của dự án.", "layer-group");
            else {
                h += "<div class='dax-cuon'><table class='klt-bang'><thead><tr><th style='width:48px'>STT</th><th style='min-width:160px'>Địa bàn</th>" +
                    KLT_COT.map(function (c) { return "<th>" + c[1] + (c[2] ? "<br><small>(m / hộp)</small>" : "<br><small>(m)</small>") + "</th>"; }).join("") + "<th>Còn lại<br><small>(m / hộp)</small></th>" + (st.sua ? "<th style='width:44px'></th>" : "") + "</tr></thead><tbody>" +
                    st.kl.map(function (r, i) {
                        var cl = conLai(r);
                        return "<tr><td class='giua'>" + (i + 1) + "</td><td>" + (st.sua ? "<input class='ten' data-r='" + i + "' data-c='DiaBan' maxlength='300' value='" + E(r.DiaBan || "") + "' aria-label='Địa bàn'>" : E(r.DiaBan)) + "</td>" +
                            KLT_COT.map(function (c) { return oSo(r, i, c); }).join("") +
                            "<td class='so klt-con" + (cl < 0 ? " dax-am" : "") + "' title='= Kiểm tra mới nhất − Hồ sơ loại (= Vĩnh viễn + Có thời hạn)'>" + so2(cl) + " m<small>(" + so0(conHop(r)) + " hộp)</small></td>" +
                            (st.sua ? "<td class='giua'><button type='button' class='btn btn-link p-0 text-danger' data-klt-xoa='" + i + "' title='Bỏ dòng' aria-label='Bỏ dòng'><i class='fas fa-trash-alt' aria-hidden='true'></i></button></td>" : "") + "</tr>";
                    }).join("") +
                    "<tr class='klt-tong'><td colspan='2' class='giua'>TỔNG CỘNG</td>" + KLT_COT.map(function (c) { return "<td class='so'>" + so2(t[c[0]]) + " m" + (c[2] ? "<small>(" + so0(t[c[2]]) + " hộp)</small>" : "") + "</td>"; }).join("") +
                    "<td class='so klt-con" + (tCon < 0 ? " dax-am" : "") + "'>" + so2(tCon) + " m<small>(" + so0(tConHop) + " hộp)</small></td>" + (st.sua ? "<td></td>" : "") + "</tr>" +
                    "<tr class='klt-tl'><td colspan='2' class='giua'>Tỷ lệ khối lượng</td>" + KLT_COT.map(function (c) { return "<td class='so'>" + (c[0] === "PhuLucDieuChinh" || c[0] === "KiemTraTruoc" ? "" : tl(t[c[0]])) + "</td>"; }).join("") +
                    "<td class='so'>" + tl(tCon) + "</td>" + (st.sua ? "<td></td>" : "") + "</tr>" +
                    "<tr class='klt-dk'><td colspan='2' class='giua'>Khối lượng dự kiến số hóa<br><small style='font-weight:400'>(≈ " + pt(st.ch.TyLeSoHoa) + " cột Có thời hạn)</small></td><td colspan='4'></td>" +
                    "<td class='so'><b>≈ " + so2(duKien) + " m</b><small>(" + pt(st.ch.TyLeSoHoa) + " × " + so2(t.CoThoiHan) + " m)</small></td><td></td><td></td>" + (st.sua ? "<td></td>" : "") + "</tr>" +
                    "</tbody></table></div>";
                var ghi = String(st.ch.GhiChu || "").split(/\r?\n/).map(function (s) { return s.replace(/^\s*[-•*]\s*/, "").trim(); }).filter(Boolean);
                h += "<div class='klt-duoi'><div class='klt-kpi'>" +
                    "<div><i class='fas fa-clipboard-check' aria-hidden='true'></i><span><small>Tổng khối lượng kiểm tra mới nhất</small><b>" + so2(ktm) + " m</b><em>Phụ lục điều chỉnh " + so2(t.PhuLucDieuChinh) + " m · trước đây " + so2(t.KiemTraTruoc) + " m</em></span></div>" +
                    "<div><i class='fas fa-box' aria-hidden='true'></i><span><small>Còn lại (Vĩnh viễn + Có thời hạn)</small><b>" + so2(tCon) + " m</b><em>" + so0(tConHop) + " hộp · " + tl(tCon) + " khối lượng</em></span></div>" +
                    "<div><i class='fas fa-scanner' aria-hidden='true'></i><span><small>Khối lượng dự kiến số hóa</small><b>≈ " + so2(duKien) + " m</b><em>" + pt(st.ch.TyLeSoHoa) + " × " + so2(t.CoThoiHan) + " m Có thời hạn</em></span></div></div>" +
                    "<section class='dax-hop' style='margin:0'><div class='dax-dau'><h3><i class='fas fa-chart-pie' aria-hidden='true'></i>Cơ cấu khối lượng kiểm tra mới nhất</h3></div><div style='padding:10px 12px'>" +
                    (ktm > 0 ? (function () { var p = [{ t: "Vĩnh viễn", v: t.VinhVien }, { t: "Có thời hạn", v: t.CoThoiHan }, { t: "Hồ sơ loại", v: t.HoSoLoai }];
                        return "<div class='dax-tron'>" + donut(p, ktm, so2(ktm), "mét") + "<ul>" + p.map(function (x, i) { return "<li><i style='background:" + MAU[i % MAU.length] + "'></i><span>" + x.t + "</span><b>" + so2(x.v) + "</b><em>" + tl(x.v) + "</em></li>"; }).join("") + "</ul></div>"; })()
                        : TRONG("Chưa có khối lượng kiểm tra mới nhất", "chart-pie")) + "</div></section>" +
                    "<section class='dax-hop klt-gc' style='margin:0'><div class='dax-dau'><h3><i class='fas fa-sticky-note' aria-hidden='true'></i>Ghi chú</h3></div>" +
                    (st.sua ? "<div class='klt-ch'><label>Số hộp / mét<input inputmode='decimal' data-ch='HopMoiMet' value='" + String(hopM()).replace(".", ",") + "'></label><label>Tỷ lệ số hoá (%)<input inputmode='decimal' data-ch='TyLeSoHoa' value='" + String(N(st.ch.TyLeSoHoa)).replace(".", ",") + "'></label></div>" +
                        "<div style='padding:0 12px 12px'><textarea data-ch='GhiChu' maxlength='2000' placeholder='Mỗi dòng một ý' aria-label='Ghi chú'>" + E(st.ch.GhiChu || "") + "</textarea></div>"
                        : "<ul>" + ghi.map(function (s) { return "<li>" + E(s) + "</li>"; }).join("") +
                        "<li>Còn lại = Kiểm tra mới nhất − Hồ sơ loại; hộp quy đổi " + String(hopM()).replace(".", ",") + " hộp / mét khi không nhập số hộp thực.</li></ul>") + "</section></div>";
            }
            var f = document.activeElement, fk = f && f.getAttribute && (f.getAttribute("data-r") + "|" + f.getAttribute("data-c") + "|" + f.getAttribute("data-ch")), pos = f && f.selectionStart;
            w.$t.html(h);
            if (fk && fk !== "null|null|null") { var e2 = w.$t.find("input,textarea").filter(function () { return (this.getAttribute("data-r") + "|" + this.getAttribute("data-c") + "|" + this.getAttribute("data-ch")) === fk; })[0]; if (e2) { e2.focus(); try { e2.setSelectionRange(pos, pos); } catch (x) { } } }
            veChan();
        }
        function veChan() {
            var co = !!st.duAnId, tl = st.mau === "tl";
            if (!tl) { w.$c.html((st.nhung && o.moDiaBan && st.coQuyen && RE_TL.test((st.ma || "") + " " + (st.ten || "")) ? "<button type='button' class='btn btn-light border' data-klt-modia title='Nhập bảng khối lượng tài liệu lưu trữ – số hoá theo địa bàn (mét / hộp)'><i class='fas fa-map-marked-alt mr-1' aria-hidden='true'></i>Nhập theo địa bàn</button>" : "") +
                (co && st.cv.length ? "<button type='button' class='btn btn-light border' data-klt-xuat><i class='fas fa-file-excel mr-1' aria-hidden='true'></i>Xuất Excel</button>" : "") + (st.nhung ? "" : "<button type='button' class='btn btn-light border' data-klt-dong>Đóng</button>")); return; }
            w.$c.html((co && st.sua ? "<button type='button' class='btn btn-light border' data-klt-them><i class='fas fa-plus mr-1' aria-hidden='true'></i>Thêm địa bàn</button>" : "") +
                (co && st.coQuyen ? "<button type='button' class='btn btn-light border' data-klt-ls title='Lịch sử các lần lưu + phục hồi'><i class='fas fa-history mr-1' aria-hidden='true'></i>Lịch sử</button>" : "") +
                (co && st.kl.length && !st.sua ? "<button type='button' class='btn btn-light border' data-klt-xuat><i class='fas fa-file-excel mr-1' aria-hidden='true'></i>Xuất Excel</button>" : "") +
                (co && st.coQuyen && !st.sua ? "<button type='button' class='btn btn-primary' data-klt-sua><i class='fas fa-pen mr-1' aria-hidden='true'></i>Sửa</button>" : "") +
                (st.sua ? "<button type='button' class='btn btn-light border' data-klt-huy>Huỷ</button><button type='button' class='btn btn-primary' data-klt-luu" + (st.ban ? "" : " disabled") + "><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu</button>"
                    : (st.nhung ? "" : "<button type='button' class='btn btn-light border' data-klt-dong>Đóng</button>")));
        }
        function luu() {
            var dong = st.kl.map(function (r, i) {
                var x = { Id: r.Id || "", ThuTu: i + 1, DiaBan: $.trim(r.DiaBan || ""), GhiChu: r.GhiChu || "" };
                KLT_COT.forEach(function (c) { x[c[0]] = r[c[0]] == null || r[c[0]] === "" ? null : N(r[c[0]]); if (c[2]) x[c[2]] = r[c[2]] == null || r[c[2]] === "" ? null : Math.round(N(r[c[2]])); });
                return x;
            });
            if (dong.some(function (r) { return !r.DiaBan; })) return bao("Còn dòng chưa nhập tên địa bàn.");
            if (dong.some(function (r) { return N(r.HoSoLoai) > N(r.KiemTraMoi) + 1e-9; }) && !confirm("Có địa bàn «Hồ sơ loại» lớn hơn «Kiểm tra mới nhất» (Còn lại âm). Vẫn lưu?")) return;
            var $b = w.$c.find("[data-klt-luu]").prop("disabled", true);
            hstd("hstd-ghi", "KL-LUU", { DuAnId: st.duAnId, ThaoTac: "Lưu", Dong: dong, CauHinh: { HopMoiMet: hopM(), TyLeSoHoa: N(st.ch.TyLeSoHoa), GhiChu: st.ch.GhiChu || "" } })
                .done(function () { bao("Đã lưu " + KLT_TEN.toLowerCase() + ".", "ok"); nap(); }).fail(function (e) { bao(e); $b.prop("disabled", false); });
        }
        function lichSu() {   // 07/12: hiện ngay trong khung, không mở cửa sổ riêng
            var tieu = "<div class='klt-tieude'>LỊCH SỬ CẬP NHẬT — TÀI LIỆU LƯU TRỮ – SỐ HOÁ</div>";
            w.$c.html("<button type='button' class='btn btn-light border' data-klt-quaylai><i class='fas fa-arrow-left mr-1' aria-hidden='true'></i>Quay lại bảng</button>");
            w.$t.html(dsDuAn() + tieu + DANG("Đang đọc lịch sử…"));
            hstd("hstd-doc", "KL-LS", { DuAnId: st.duAnId }).done(function (b) {
                var l = b[0] || [];
                if (!l.length) return w.$t.html(dsDuAn() + tieu + TRONG("Chưa có lần lưu nào.", "history"));
                w.$t.html(dsDuAn() + tieu + "<p class='text-muted' style='font-size:13px'>Mỗi lần lưu / phục hồi, bảng trước đó được chụp lại. «Phục hồi» đưa bảng về đúng trạng thái trước lần đó (trạng thái hiện tại cũng được chụp lại).</p><ul class='klt-ls list-unstyled mb-0'>" +
                    l.map(function (x) { return "<li><div><b>" + E(x.ThaoTac || "Lưu") + "</b> · " + E(x.Nguoi || "") + "<small>" + E(String(x.Ngay || "").replace("T", " ").slice(0, 16)) + " · trước đó " + N(x.SoDong) + " địa bàn</small></div>" +
                        (st.coQuyen ? "<button type='button' class='btn btn-light border' data-klt-lo='" + E(x.Lo) + "'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi</button>" : "") + "</li>"; }).join("") + "</ul>");
            }).fail(function (e) { w.$t.html(TRONG(e, "exclamation-circle")); });
        }
        function xuat() {
            if (!window.sbXuatSo) return; var c = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 110 }; }, cot = [c("STT", "so", 50), c("Địa bàn", "chu", 200)];
            KLT_COT.forEach(function (k) { cot.push(c(k[1] + " (m)", "so")); if (k[2]) cot.push(c(k[1] + " (hộp)", "so", 90)); }); cot.push(c("Còn lại (m)", "so")); cot.push(c("Còn lại (hộp)", "so", 90));
            function hang(stt, ten, f, fh, con, conH) { var o2 = [stt, ten]; KLT_COT.forEach(function (k) { o2.push(f(k)); if (k[2]) o2.push(fh(k)); }); o2.push(con); o2.push(conH); return { O: o2 }; }
            var dong = st.kl.map(function (r, i) { return hang(i + 1, r.DiaBan, function (k) { return N(r[k[0]]); }, function (k) { return hopCua(r, k); }, conLai(r), conHop(r)); });
            dong.push(hang("", "TỔNG CỘNG", function (k) { return tong(function (r) { return N(r[k[0]]); }); }, function (k) { return tong(function (r) { return hopCua(r, k); }); }, tong(conLai), tong(conHop)));
            window.sbXuatSo([{ Ten: "Khối lượng thi công", Cot: cot, Dong: dong }], "KhoiLuongThiCong_" + String(st.ma || "DuAn").replace(/[^\w.-]+/g, "_"), (st.ten || KLT_TEN));
        }
        function xuatCv() {
            if (!window.sbXuatSo) return; var c = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 110 }; };
            var dong = st.cv.map(function (x, i) { var d = doCv(x); return { O: [i + 1, CV_NHOM[x.nhom][1], x.ten, d.dv, d.kh, d.tong, d.kh != null ? d.kh - d.tong : null, x.gio, x.nguoi].concat(st.tien ? [x.tien] : []) }; });
            window.sbXuatSo([{ Ten: "Khối lượng thi công", Cot: [c("STT", "so", 50), c("Nhóm", "chu", 140), c("Công việc", "chu", 240), c("Đơn vị", "chu", 80), c("Dự kiến (kế hoạch ban đầu)", "so", 130), c("Tổng khối lượng (chấm công)", "so", 130), c("Còn lại (so với kế hoạch)", "so", 130), c("Giờ công", "so"), c("Số người", "so", 80)].concat(st.tien ? [c("Thành tiền", "so", 120)] : []), Dong: dong }],
                "KhoiLuongThiCong_" + String(st.ma || "DuAn").replace(/[^\w.-]+/g, "_"), st.ten || KLT_TEN);
        }
        function boSua() { return !st.ban || confirm("Bảng có thay đổi chưa lưu. Bỏ thay đổi?"); }
        var hen = null, dongGoc = w.dong;
        w.dong = function () { if (st.sua && !boSua()) return; dongGoc(); };
        w.$m.find(".dax-csdong").off("click").on("click", function () { w.dong(); });
        w.$m.off("mousedown").on("mousedown", function (e) { if (e.target === this) w.dong(); });
        w.$m.on("click", "[data-klt-dong]", function () { w.dong(); })
            .on("click", "[data-klt-sua]", function () { st.sua = true; st.ban = false; if (!st.kl.length) st.kl.push({ DiaBan: "" }); ve(); })
            .on("click", "[data-klt-huy]", function () { if (boSua()) nap(); })
            .on("click", "[data-klt-them]", function () { st.kl.push({ DiaBan: "" }); st.ban = true; ve(); w.$t.find("input[data-c='DiaBan']").last().trigger("focus"); })
            .on("click", "[data-klt-xoa]", function () { st.kl.splice(+this.getAttribute("data-klt-xoa"), 1); st.ban = true; ve(); })
            .on("click", "[data-klt-luu]", luu)
            .on("click", "[data-klt-ls]", lichSu)
            .on("click", "[data-klt-quaylai]", function () { nap(); })
            .on("click", "[data-klt-modia]", function () { o.moDiaBan(); })
            .on("click", "[data-klt-lo]", function () {
                if (!confirm("Đưa bảng khối lượng về trạng thái trước lần này?")) return;
                var $b = $(this).prop("disabled", true);
                hstd("hstd-ghi", "KL-PHUCHOI", { DuAnId: st.duAnId, Lo: this.getAttribute("data-klt-lo") }).done(function () { bao("Đã phục hồi.", "ok"); nap(); }).fail(function (e) { bao(e); $b.prop("disabled", false); });
            })
            .on("click", "[data-klt-xuat]", function () { if (st.mau === "cv") xuatCv(); else xuat(); })
            .on("click", "[data-klt-mau]", function () { var m2 = this.getAttribute("data-klt-mau"); if (m2 === st.mau || (st.sua && !boSua())) return; st.mau = m2; nap(); })
            .on("click", "[data-klt-xem]", function () { st.xem = this.getAttribute("data-klt-xem"); veCv(); })
            .on("change", "[data-klt-duan]", function () {
                if (st.sua && !boSua()) { this.value = st.duAnId; return; }
                var v = this.value, d = (o.dsDuAn || []).filter(function (x) { return String(x.Id) === v; })[0];
                st.duAnId = v; st.ten = d ? d.Ten : ""; st.ma = ""; nap();
            })
            .on("input", "[data-r]", function () {
                var r = st.kl[+this.getAttribute("data-r")], c = this.getAttribute("data-c");
                r[c] = c === "DiaBan" ? this.value : (this.value.trim() === "" ? null : docSo(this.value)); st.ban = true;
                w.$c.find("[data-klt-luu]").prop("disabled", false); clearTimeout(hen); hen = setTimeout(ve, 700);
            })
            .on("input", "[data-ch]", function () { var c = this.getAttribute("data-ch"); st.ch[c] = c === "GhiChu" ? this.value : docSo(this.value); st.ban = true; w.$c.find("[data-klt-luu]").prop("disabled", false); if (c !== "GhiChu") { clearTimeout(hen); hen = setTimeout(ve, 700); } })
            .on("keydown", function (e) { if (e.key === "Escape" && st.sua && st.ban && !confirm("Bảng có thay đổi chưa lưu. Bỏ thay đổi?")) { e.stopPropagation(); return; } if (st.sua && (e.ctrlKey || e.metaKey) && (e.key === "s" || e.key === "S")) { e.preventDefault(); clearTimeout(hen); if (st.ban) luu(); } });
        nap();
        return w;
    }
    window.SBDaXem = {
        khoiLuong: khoiLuong,   // 07/12: «Khối lượng thi công dự án» (nhóm Chấm công – Sản lượng dự án)
        _bo: function (o) { return BO[o.duAnId] || (BO[o.duAnId] = Bo(o)); },
        khoiTao: function (o) {
            css(); var bo = Bo(o); BO[o.duAnId] = bo; o.bc = BoBC(o);
            var $k = $(o.kpi);
            function the(icon, nhan, so, phu, lop, title) { return "<div class='dax-the'" + (title ? " title='" + E(title) + "'" : "") + "><i class='fas fa-" + icon + "' aria-hidden='true'></i><div class='dax-tg'><small>" + E(nhan) + "</small><b>" + so + "</b>" + (phu ? "<em class='" + (lop || "") + "'>" + phu + "</em>" : "") + "</div></div>"; }
            function veKpi(tq, cv, hd) {
                var kh = tq ? N(tq.KeHoach) : 0, tt = tq ? N(tq.TongThucTe) : 0, tl = kh ? tt * 100 / kh : 0, kt = ngayD(o.ketThuc), con = kt ? soNgay(homNay(), kt) : null;
                var td = N(o.tienDo); if (cv && cv.length) { var w = 0, s = 0; cv.forEach(function (v) { var ww = Math.max(N(v.GioCongDuKien), 1); w += ww; s += ww * (v.TrangThaiId === 6 ? 100 : N(v.TienDo)); }); if (w) td = s / w; }
                $k.html("<div class='dax-kpi'>" +
                    the("file-contract", "Giá trị hợp đồng", trd(o.giaTriHD) + " <small class='d-inline'>trđ</small>", o.tongDuToan ? "Dự toán " + trd(o.tongDuToan) + " trđ" : "", "", n0(o.giaTriHD) + " đồng") +
                    the("coins", "Chi phí kế hoạch", tq ? trd(kh) + " <small class='d-inline'>trđ</small>" : "—", tq ? (tq.TrangThaiKHText ? "Kế hoạch " + E(tq.TrangThaiKHText.toLowerCase()) : "Chưa có kế hoạch") : "Chưa đọc được", "", n0(kh) + " đồng") +
                    the("hand-holding-usd", "Chi phí thực tế", tq ? trd(tt) + " <small class='d-inline'>trđ</small>" : "—", tq ? "Đã chi " + trd(tq.DaChi, 1) + (N(tq.DuKienChi) ? " · dự kiến " + trd(tq.DuKienChi, 1) : "") : "", "", n0(tt) + " đồng") +
                    "<div class='dax-the'><div class='dax-vong' style='--p:" + Math.min(100, tl).toFixed(0) + ";--vm:" + (tl > 100 ? "var(--color-danger,#d9534f)" : tl >= 80 ? "var(--color-warning,#e0a100)" : "var(--color-success,#2e9d5b)") + "'><span>" + (kh ? pt(tl) : "—") + "</span></div><div class='dax-tg'><small>Tỷ lệ đã chi</small><b>" + (kh ? pt(tl) : "—") + "</b><em>" + (kh ? trd(tt, 1) + " / " + trd(kh, 1) + " trđ" : "Chưa có kế hoạch") + "</em></div></div>" +
                    the("chart-bar", "Tiến độ dự án", pt(td, 0), cv && cv.length ? "Theo " + cv.length + " công việc" : "Theo hồ sơ dự án") +
                    the("calendar-check", "Hạn hoàn thành", kt ? dd(kt) : "Chưa xác định", con == null ? "" : con < 0 ? "Quá hạn " + (-con) + " ngày" : "Còn " + con + " ngày", con != null && con < 0 ? "is-xau" : "is-tot") +
                    "<div data-dax-vande>" + theVanDe(hd) + "</div></div>");
                if (cv && cv.length) o._td = td;
            }
            // 06/12/2026 — thẻ «Vấn đề cần xử lý» (kiến nghị / phát sinh chờ xử lý của tab Báo cáo, HT_HOATDONG RefType DUAN_BAOCAO)
            function theVanDe(hd) {
                var cho = (hd || []).filter(function (x) { return x.Loai === "VIEC" && x.TrangThai === 1; }), kc = cho.filter(function (x) { return mucCua(x.TieuDe).k === "KC"; }).length;
                return "<div class='dax-the' role='button' tabindex='0' data-dax-mobc title='Mở tab Báo cáo'><i class='fas fa-exclamation-triangle' aria-hidden='true' style='color:" + (cho.length ? "var(--color-danger,#d9534f)" : "var(--primary-color)") + "'></i><div class='dax-tg'><small>Vấn đề cần xử lý</small><b" + (cho.length ? " style='color:var(--color-danger,#d9534f)'" : "") + ">" + (hd ? ("0" + cho.length).slice(-2) : "—") + "</b><em" + (kc ? " class='is-xau'" : "") + ">" + (hd ? (kc ? "(" + ("0" + kc).slice(-2) + " khẩn cấp)" : "Không có việc khẩn cấp") : "") + "</em></div></div>";
            }
            o.capNhatKpiBc = function (hd) { var $v = $k.find("[data-dax-vande]"); if ($v.length) $v.replaceWith(theVanDe(hd)); else o._hd = hd; };
            $k.on("click keydown", "[data-dax-mobc]", function (e) { if (e.type === "keydown" && e.key !== "Enter") return; $("#baocao-tab").trigger("click"); var t = document.getElementById("baocao-tab"); if (t) t.scrollIntoView({ block: "nearest" }); });
            o.taiKpi = function () { $.when(bo.tq().then(null, function () { return $.Deferred().resolve(null); }), bo.cv().then(null, function () { return $.Deferred().resolve([]); }), o.bc.hd().then(null, function () { return $.Deferred().resolve(null); })).done(function (tq, cv, hd) { veKpi(tq, cv, hd); o._cv = cv; o.capNhatDem(); }); };
            o.capNhatDem = function () {
                var dat = function (id, n) { var $b = $(id); if (!$b.length) return; var $s = $b.find("[data-dax-dem]"); if (!$s.length) $s = $("<span data-dax-dem class='ml-1'></span>").appendTo($b); $s.text(n == null ? "" : "(" + n + ")"); };
                if (o._cv) dat("#congviec-tab", o._cv.length);
                if (o.soNhanSu != null) dat("#phancongnhansu-tab", o.soNhanSu);
                if (o.soHoSo != null) dat("#hosoduan-tab", o.soHoSo);
                bo.kh().done(function (kh) { dat("#chiphi-tab", ((kh && kh.KhoanChi) || []).length); });
            };
            veKpi(null, null, null); o.taiKpi();
            if (o.xemHoSo !== false) bo.hs().done(function (d) { var n = 0; ((d && d.Nhom) || []).forEach(function (x) { n += (x.Muc || []).length; }); o.soHoSo = n; o.capNhatDem(); });
            var tab = function (btn, el, f) { $(btn).one("click", function () { f($(el), o, bo); }); };
            tab("#kehoach-tab", "#keHoachDuAn", tabKeHoach);
            tab("#congviec-tab", "#congViecDuAn", tabCongViec);
            tab("#chiphi-tab", "#chiPhiTongQuan", tabChiPhi);
            tab("#hosoduan-tab", "#hoSoDuAnBang", tabHoSo);
            tab("#baocao-tab", "#baoCaoDuAn", tabBaoCao);
            // đến từ màn Thống kê dự án («Báo cáo dự án») → mở thẳng tab Báo cáo
            try { var mo = sessionStorage.getItem("sbDaXemTab"); if (mo && mo === "baocao|" + String(o.duAnId).toLowerCase()) { sessionStorage.removeItem("sbDaXemTab"); setTimeout(function () { $("#baocao-tab").trigger("click"); }, 300); } } catch (e) { }
        },
        chonBaoCao: chonBaoCao,
        dangKy: function (o, dongId) {
            var bo = this._bo(o);
            $.when(bo.kh(), bo.tq().then(null, function () { return $.Deferred().resolve(null); })).done(function (kh, tq) {
                var ct = (kh && kh.KeHoach && kh.KeHoach.ChiTiet) || [], tong = ct.reduce(function (a, x) { return a + N(x.ThanhTien); }, 0);
                var nhom = [], m = {}; ct.forEach(function (x) { var k = String(x.NhomViecId).toLowerCase(); if (!m[k]) { m[k] = { id: x.NhomViecId, ten: x.TenNhomViec, dong: [], tt: 0, cho: 0 }; nhom.push(m[k]); } m[k].dong.push({ x: x, kc: [], tt: 0, cho: 0 }); });
                dangKy(o, { kh: kh, nhom: nhom, tongKH: tq && N(tq.KeHoach) ? N(tq.KeHoach) : tong, tongTT: tq ? N(tq.TongThucTe) : 0, keHoachId: kh && kh.KeHoach && kh.KeHoach.Id }, dongId, function () { bo.xoa(); });
            }).fail(function (t) { window.showErrorNotify && showErrorNotify(E(t)); });
        }
    };
})(jQuery);

/* =====================================================================================
   07/12/2026 — «Hồ sơ của tôi»: CHÍNH CÁ NHÂN cập nhật hồ sơ nhân sự của mình (SBHoSoCuaToi)
   - Mở từ menu tài khoản («Hồ sơ của tôi» → ChangeProfile()) hoặc trang /ThongTinNhanSu/HoSoCuaToi.
   - Không cần quyền màn Thông tin nhân sự: BE lấy tài khoản từ token, SP tự tìm hồ sơ (không gửi Id hồ sơ).
   - Sửa tại chỗ từng trường (bấm dòng → sửa → Enter lưu / Esc huỷ). Trường «cần duyệt» (ngân hàng, CCCD, MST…) gửi đề xuất,
     phòng Nhân sự duyệt rồi mới ghi; trường tổ chức / lương chỉ xem. Lịch sử + phục hồi lần do chính mình sửa.
   - SBHoSoCuaToi.moDuyet(): hộp duyệt đề xuất cho người có quyền Cập nhật Thông tin nhân sự (tab Nhân sự).
   API FE: POST /ThongTinNhanSu/HscnApi/{doc|luu|lichsu|phuchoi|huy} · /ThongTinNhanSu/NsnApi/{tusua-ds|tusua-duyet|tusua-tuchoi}
   ===================================================================================== */
(function () {
    "use strict";
    if (window.SBHoSoCuaToi) return;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function bao(ok, msg) {
        if (ok && window.showSuccessNotify) return showSuccessNotify(msg);
        if (!ok && window.showErrorNotify) return showErrorNotify(msg);
        if (window.kendo && !ok) return alert(msg);
    }
    function goi(url, data) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json", data: JSON.stringify(data || {}), dataType: "json" }).then(function (r) {
            if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
            return r.Data;
        }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập — đăng nhập lại." : "Lỗi kết nối máy chủ.").promise(); });
    }
    function api(lenh, d) { return goi("/ThongTinNhanSu/HscnApi/" + lenh, d); }
    function nsn(lenh, d) { return goi("/ThongTinNhanSu/NsnApi/" + lenh, d); }
    function ngayVi(s) { if (!s) return ""; var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s); return m ? m[3] + "/" + m[2] + "/" + m[1] : s; }
    function gio(s) { if (!s) return ""; var d = new Date(s); return isNaN(d) ? s : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear() + " " + ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2); }
    function hien(t, v, txt) {
        if (v == null || v === "") return "";
        if (t.Kieu === "date") return ngayVi(v);
        if (t.Kieu === "bit") return v === "1" || v === "True" || v === "true" ? "Có" : "Không";
        if (t.Kieu === "so") { var n = parseFloat(v); return isNaN(n) ? v : n.toLocaleString("vi-VN"); }
        if (t.Kieu === "chon") return txt || (/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-/i.test(v) ? "" : v);   // 11/12: mã danh mục không còn tên → để trống, không hiện GUID
        return v;
    }

    /* 07/12 giao diện v2 (chủ dự án «xấu quá»): đầu gọn, tiến độ đã có/còn thiếu, chú thích 1 dòng, lọc «Chưa có», chữ trung tính, nhóm thu gọn */
    var CSS = "" +
        ".hscn{display:flex;flex-direction:column;gap:12px;min-height:413px;color:var(--text-color,#1f2937);font-size:14px}" +
        ".hscn *{box-sizing:border-box}.hscn>*{flex-shrink:0}" +
        ".hscn-dau{display:grid;grid-template-columns:auto 1fr auto;gap:6px 14px;align-items:center;padding:14px 16px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);background:var(--card-bg,#fff)}" +
        ".hscn-anh{width:52px;height:52px;border-radius:50%;object-fit:cover;background:var(--primary-color,#3166b3);color:var(--button-primary-text,#fff);display:flex;align-items:center;justify-content:center;font-size:20px;font-weight:600;flex:none}" +
        ".hscn-ten{min-width:0}.hscn-ten b{font-size:17px;font-weight:600;display:block;line-height:1.3}" +
        ".hscn-ten .p{font-size:13px;color:var(--text-muted,#6b7280);line-height:1.4;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
        ".hscn-ten .p.dv{font-size:12px}" +
        ".hscn-nut{display:flex;gap:8px}.hscn-nut .btn{min-height:41px;min-width:max-content;padding:6px 14px;font-size:14px;font-weight:500;background:var(--bg-card, #fff);border:1px solid var(--border-color,#e5e7eb);color:var(--primary-color,#3166b3);border-radius:var(--sb-bo-o,8px);box-shadow:none}" +
        ".hscn-nut .btn:hover{border-color:var(--primary-color,#3166b3)}" +
        ".hscn-tiendo{grid-column:1/-1;display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px;font-size:13px;color:var(--text-muted,#6b7280);margin-top:6px}" +
        ".hscn-tiendo .thanh{flex:1 1 160px;min-width:160px;height:6px;border-radius:3px;background:var(--border-color,#e5e7eb);overflow:hidden}.hscn-tiendo .thanh i{display:block;height:100%;background:var(--primary-color,#3166b3);border-radius:3px}" +
        ".hscn-tiendo b{color:var(--text-color,#1f2937);font-weight:600}" +
        ".hscn-loc{display:grid;grid-template-columns:1fr auto;gap:8px;align-items:center}" +
        ".hscn-tim{min-height:41px;width:100%;padding:8px 12px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);font-size:14px}" +
        ".hscn-tim:focus{outline:0;border-color:var(--primary-color,#3166b3)}" +
        ".hscn-chip{display:flex;gap:6px}.hscn-chip button{min-height:41px;min-width:max-content;padding:6px 12px;font-size:13px;border:1px solid var(--border-color,#e5e7eb);background:var(--bg-card, #fff);color:var(--text-color,#374151);border-radius:20px;cursor:pointer}" +
        ".hscn-chip button.chon{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);font-weight:600}" +
        ".hscn-chuthich{display:flex;flex-wrap:wrap;gap:4px 14px;font-size:12px;color:var(--text-muted,#6b7280);padding:0 2px}.hscn-chuthich i{margin-right:4px}" +
        ".hscn-ky{font-size:11px;margin-left:6px;vertical-align:1px}.hscn-ky.bao,.hscn-chuthich .bao{color:var(--info,#2b6cb0)}.hscn-ky.duyet,.hscn-chuthich .duyet{color:var(--warning,#b7791f)}" +
        ".hscn-nhom{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);overflow:hidden;background:var(--card-bg,#fff)}" +
        ".hscn-nhom>h6{margin:0;display:flex;align-items:center;gap:8px;min-height:44px;padding:8px 16px;font-size:14px;font-weight:600;color:var(--text-color,#1f2937);cursor:pointer;user-select:none;background:var(--card-bg,#fff)}" +
        ".hscn-nhom>h6 .so{margin-left:auto;font-size:12px;font-weight:400;color:var(--text-muted,#6b7280)}.hscn-nhom>h6 .fa-chevron-down{font-size:12px;color:var(--text-muted,#9ca3af);transition:transform .15s}" +
        ".hscn-nhom.dong>h6 .fa-chevron-down{transform:rotate(-90deg)}.hscn-nhom.dong>.ds{display:none}" +
        ".hscn-nhom>.ds{border-top:1px solid var(--border-color,#f0f1f3)}" +
        ".hscn .hscn-dong{display:grid;grid-template-columns:minmax(130px,36%) 1fr 32px;gap:4px 12px;align-items:center;padding:9px 16px;min-height:46px;border-top:1px solid var(--border-color,#f3f4f6);color:var(--text-color,#1f2937);background:transparent}" +
        ".hscn .hscn-dong:first-child{border-top:0}.hscn .hscn-dong.sua{cursor:pointer}.hscn .hscn-dong.sua:hover,.hscn .hscn-dong.sua:focus{background:var(--hover-bg,#f8fafc);outline:0}" +
        ".hscn .hscn-nhan{font-size:13px;color:var(--text-muted,#6b7280)}.hscn .hscn-gt{font-size:14px;color:var(--text-color,#1f2937);word-break:break-word}" +
        ".hscn .hscn-gt .trong{color:var(--text-muted,#9ca3af)}.hscn .hscn-gt .them{color:var(--primary-color,#3166b3);font-size:13px}" +
        ".hscn .hscn-dong.khoa .hscn-gt{color:var(--text-muted,#4b5563)}" +
        ".hscn-icon{color:var(--text-muted,#9ca3af);text-align:center;font-size:13px}.hscn-dong.sua:hover .hscn-icon{color:var(--primary-color,#3166b3)}.hscn-icon.khoa{opacity:.6;font-size:12px}" +
        ".hscn-the{display:inline-block;font-size:12px;padding:1px 8px;border-radius:10px;border:1px solid currentColor;margin-left:6px;white-space:nowrap}" +
        ".hscn-the.duyet,.hscn-the.cho{color:var(--warning,#b7791f)}.hscn-the.bao{color:var(--info,#2b6cb0)}.hscn-the.cho{font-weight:600}.hscn-the.tc{color:var(--danger,#c0392b)}" +
        ".hscn-cho{grid-column:2/-1;font-size:13px;color:var(--warning,#b7791f)}.hscn-cho a{margin-left:8px;cursor:pointer;text-decoration:underline}" +
        ".hscn-sua{grid-column:1/-1;display:flex;gap:8px;flex-wrap:wrap;align-items:center;padding:6px 0 2px}" +
        ".hscn-sua .o{flex:1 1 220px;min-height:41px;padding:8px 10px;border:1px solid var(--primary-color,#3166b3);border-radius:var(--sb-bo-o,8px);font-size:14px}" +
        ".hscn-sua textarea.o{min-height:70px}.hscn-sua .btn{min-height:41px;min-width:max-content;padding:6px 18px;font-size:14px;border-radius:var(--sb-bo-o,8px)}" +
        ".hscn-sua .ghichu{flex-basis:100%;font-size:12px;color:var(--text-muted,#6b7280)}" +
        ".hscn-rong{display:flex;align-items:center;justify-content:center;min-height:300px;text-align:center;padding:20px;color:var(--text-muted,#6b7280)}" +
        /* hộp nổi: lịch sử / duyệt — ✕, Esc, bấm nền đều đóng; điện thoại toàn màn */
        ".hscn-nen{position:fixed;inset:0;background:rgba(0,0,0,.35);z-index:100100;display:flex;align-items:center;justify-content:center}" +
        ".hscn-hop{background:var(--card-bg,#fff);border-radius:var(--sb-bo-khung,10px);width:min(760px,94vw);max-height:88vh;display:flex;flex-direction:column;box-shadow:0 10px 40px rgba(0,0,0,.25);font-size:14px}" +
        ".hscn-hop>header{display:flex;align-items:center;gap:8px;padding:10px 16px;border-bottom:1px solid var(--border-color,#e5e7eb)}.hscn-hop>header b{flex:1;font-size:15px;font-weight:600}" +
        ".hscn-hop>header button{min-width:41px;min-height:41px;border:0;background:none;font-size:18px;cursor:pointer;color:var(--text-muted,#6b7280)}" +
        ".hscn-hop>.than{overflow:auto;padding:4px 16px 12px;min-height:300px}" +
        ".hscn-ls{display:grid;grid-template-columns:1fr auto;gap:4px 10px;align-items:center;padding:10px 0;border-top:1px solid var(--border-color,#f0f1f3)}.hscn-ls:first-child{border-top:0}" +
        ".hscn-ls .t{font-size:12px;color:var(--text-muted,#6b7280)}.hscn-ls .btn{min-height:41px;min-width:max-content;padding:6px 12px;font-size:13px;background:var(--bg-card, #fff);border:1px solid var(--border-color,#e5e7eb);color:var(--primary-color,#3166b3);border-radius:var(--sb-bo-o,8px)}" +
        ".hscn-ls del{color:var(--text-muted,#9ca3af)}.hscn-ls .nut{display:flex;gap:8px;flex-wrap:wrap;align-items:center}" +
        /* 11/12/2026 3 thẻ lương / thưởng năm / ngày tăng lương */
        ".hscn-luong{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}.hscn-luong:empty{display:none}" +
        ".hscn-lt{display:grid;gap:2px;padding:12px 14px;border:1px solid var(--border-color,#e5e7eb);border-left:3px solid var(--primary-color);border-radius:var(--sb-bo-khung,10px);background:var(--card-bg,#fff);min-width:0}" +
        ".hscn-lt small{font-size:12px;color:var(--text-muted,#6b7280)}.hscn-lt b{font-size:20px;line-height:1.25;color:var(--text-title-color,#1f2937)}.hscn-lt .p{font-size:12px;color:var(--text-muted,#6b7280)}" +
        ".hscn-lt.thuong{border-left-color:var(--warning-color, #d97706)}.hscn-lt.tang{border-left-color:var(--success-color, #16a34a)}.hscn-lt .len{color:var(--color-success-text, #15803d)}.hscn-lt .xuong{color:var(--color-danger-text, #dc2626)}" +
        ".hscn-lt .an{display:flex;align-items:center;justify-content:space-between;gap:8px}.hscn-lt .an button{border:0;background:none;color:var(--text-muted,#6b7280);min-width:32px;min-height:32px;padding:0}" +
        ".hscn-luong.giau .so-tien{filter:blur(7px);user-select:none}" +
        "@media (max-width:767.98px){.hscn-luong{grid-template-columns:1fr}}" +
        "@media (max-width:767.98px){.hscn-dau{grid-template-columns:auto 1fr;padding:12px}.hscn-nut{grid-column:1/-1}.hscn-nut .btn{flex:1}" +
        ".hscn-ten .p{white-space:normal}.hscn .hscn-dong{grid-template-columns:1fr 32px;padding:8px 12px}.hscn .hscn-nhan{grid-column:1/-1}.hscn-cho{grid-column:1/-1}.hscn-nhom>h6{padding:8px 12px}" +
        ".hscn-loc{grid-template-columns:1fr}.hscn-chip button{flex:1}.hscn-sua .btn{flex:1}" +
        ".hscn-hop{width:100vw;height:100vh;max-height:none;border-radius:0}}" +
        /* 11/12/2026 chiều — bố cục hình 33–34; MÀU CHỈ THEO BIẾN THEME (--primary-color, --color-success…), không đặt màu cứng */
        ".hscn{gap:14px}.hscn .trong{color:var(--text-muted,#9ca3af)}" +
        ".hscn-dau{grid-template-columns:auto minmax(0,1.5fr) minmax(0,1fr) auto;gap:6px 20px;align-items:start;padding:16px 18px}" +
        ".hscn-anhkhung{position:relative;grid-row:span 1}.hscn-anhkhung .hscn-anh{width:104px;height:104px;border-radius:var(--sb-bo-khung,10px);font-size:36px}" +
        ".hscn-qr{position:absolute;right:-8px;bottom:-8px}.hscn-qr img,.hscn-qr canvas{width:40px!important;height:40px!important;border:2px solid var(--bg-card,#fff);border-radius:6px;background:var(--bg-card,#fff)}" +
        ".hscn-ten .hang{display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px;margin-bottom:6px}.hscn-ten .hang b{display:inline;font-size:19px;color:var(--text-title-color,var(--primary-color))}" +
        ".hscn-ten .hang .ma{font-weight:600}.hscn-ten .p{display:flex;align-items:center;gap:8px;font-size:13.5px;color:var(--text-color,#374151);white-space:normal;margin-top:4px}" +
        ".hscn-ten .p>i,.hscn-lienhe i{width:16px;text-align:center;color:var(--primary-color);flex:none}.hscn-ten .gach{color:var(--border-color,#d1d5db);margin:0 2px}.hscn-ten .dv{color:var(--text-muted,#6b7280);font-size:12.5px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;min-width:0}" +
        ".hscn-tt{display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:600;padding:2px 10px;border-radius:12px;background:var(--color-success-bg,var(--success-bg));color:var(--color-success-text,var(--color-success))}.hscn-tt i{width:7px;height:7px;border-radius:50%;background:var(--color-success,var(--success-color))}" +
        ".hscn-lienhe{display:grid;gap:10px;padding-left:20px;border-left:1px solid var(--border-color,#e5e7eb);font-size:13.5px;min-width:0;align-self:center}.hscn-lienhe>div{display:flex;gap:10px;align-items:center;min-width:0}" +
        ".hscn-lienhe span,.hscn-lienhe a{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.hscn-lienhe a{color:var(--text-color,#1f2937)}" +
        ".hscn-nut{flex-direction:column;align-items:stretch}.hscn-nut .hscn-nutchinh{border-color:var(--primary-color);color:var(--primary-color)}" +
        ".hscn-tiendo{margin-top:2px}" +
        ".hscn-4o{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}" +
        ".hscn-o{display:flex;gap:12px;align-items:center;padding:12px 14px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff);min-width:0}" +
        ".hscn-o>div{min-width:0;flex:1}.hscn-o .ic{flex:none;width:44px;height:44px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:19px;background:var(--primary-subtle,var(--primary-color-soft));color:var(--primary-color)}" +
        ".hscn-o.bh .ic{background:var(--color-success-bg,var(--success-bg));color:var(--color-success,var(--success-color))}.hscn-o.hd .ic{background:var(--color-warning-bg,var(--warning-bg));color:var(--color-warning,var(--warning-color))}" +
        ".hscn-o small{font-size:12.5px;color:var(--text-muted,#6b7280)}.hscn-o b{display:block;font-size:18px;line-height:1.3;color:var(--text-title-color,var(--text-color));overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
        ".hscn-o b small{font-size:12px;font-weight:400;margin-left:2px}.hscn-o .p{display:block;font-size:12px;color:var(--text-muted,#6b7280);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
        ".hscn-o .an{display:flex;align-items:center;justify-content:space-between;gap:6px}" +
        ".hscn-giau{border:0;background:none;color:var(--text-muted,#6b7280);min-width:32px;min-height:32px;padding:0;cursor:pointer}.hscn-giau:hover{color:var(--primary-color)}" +
        ".hscn.giau .so-tien,.hscn-giauhop .so-tien{filter:blur(7px);user-select:none}" +
        ".hscn-tabs{display:flex;gap:6px;overflow-x:auto;overflow-y:hidden;scrollbar-width:thin;padding:4px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff)}" +
        ".hscn-tabs button{flex:1 0 auto;display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:41px;min-width:max-content;padding:6px 14px;border:0;border-radius:var(--sb-bo-o,8px);background:none;color:var(--text-color,#374151);font-size:14px;cursor:pointer;white-space:nowrap}" +
        ".hscn-tabs button:hover{background:var(--primary-subtle,var(--primary-color-soft))}.hscn-tabs button.chon{background:var(--primary-color);color:var(--primary-color-contrast,#fff);font-weight:600}" +
        ".hscn-tabnoi{display:flex;flex-direction:column;gap:12px;min-height:300px}" +
        ".hscn-luoi{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;align-items:start}" +
        ".hscn-khoi{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff);overflow:hidden;min-width:0}" +
        ".hscn-khoi>h6{margin:0;display:flex;align-items:center;gap:8px;min-height:46px;padding:6px 14px;font-size:14.5px;font-weight:600;color:var(--text-title-color,var(--text-color));border-bottom:1px solid var(--border-color,#f0f1f3)}" +
        ".hscn-khoi>h6>i{color:var(--primary-color)}" +
        ".hscn-nutsua{margin-left:auto;display:inline-flex;align-items:center;gap:6px;min-height:34px;min-width:max-content;padding:4px 12px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color);font-size:13px;font-weight:500;cursor:pointer}" +
        ".hscn-nutsua:hover,.hscn-khoi.dangsua .hscn-nutsua{border-color:var(--primary-color)}" +
        ".hscn-khoi>.ds{padding:4px 0}" +
        ".hscn-khoi .hscn-dong{grid-template-columns:minmax(120px,40%) 1fr 24px;min-height:34px;padding:5px 16px;border-top:0}" +
        ".hscn-khoi:not(.dangsua) .hscn-dong .hscn-icon{visibility:hidden}.hscn-khoi:not(.dangsua) .hscn-dong.sua{cursor:default}.hscn-khoi:not(.dangsua) .hscn-dong.sua:hover{background:none}" +
        ".hscn-khoi:not(.dangsua) .hscn-gt .them{color:var(--text-muted,#9ca3af)}.hscn-khoi.dangsua .hscn-dong{min-height:42px;border-top:1px dashed var(--border-color,#eef0f2)}" +
        ".hscn-khoi.dangsua .hscn-dong:first-child{border-top:0}.hscn-khoi .hscn-dong.phu .hscn-gt{color:var(--text-color,#1f2937)}" +
        ".hscn-khac{display:flex;flex-direction:column;gap:8px}.hscn-khac .tieude{display:flex;gap:8px;align-items:center;font-weight:600;font-size:14px;color:var(--text-title-color,var(--text-color))}.hscn-khac .tieude i{color:var(--primary-color)}" +
        ".hscn-cuon{overflow-x:auto}.hscn-bang{width:100%;border-collapse:collapse;font-size:13px}" +
        ".hscn-bang th{background:var(--primary-subtle,var(--primary-color-soft));color:var(--text-title-color,var(--text-color));font-weight:600;font-size:12.5px;padding:8px 10px;text-align:left;vertical-align:middle;white-space:nowrap;border-bottom:1px solid var(--border-color,#e5e7eb)}" +
        ".hscn-bang th small{font-weight:400;color:var(--text-muted,#6b7280)}.hscn-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color,#f0f1f3);vertical-align:middle}" +
        ".hscn-bang tr.hien td{background:var(--primary-subtle,var(--primary-color-soft))}.hscn-bang .so{text-align:right;white-space:nowrap}.hscn-bang .giua{text-align:center}.hscn-bang tr.hien .so b{color:var(--primary-color)}" +
        ".hscn-bang .cancu{max-width:260px}.hscn-bang .cancu i{color:var(--primary-color);margin-right:6px}.hscn-bang .cancu span{display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}" +
        ".hscn-bang .cancu{display:flex;align-items:flex-start}.hscn-bang .cancu i{margin-top:3px}" +
        ".hscn-tt.nghi{background:var(--bg-body,#f3f4f6);color:var(--text-muted,#6b7280)}.hscn-tt.nghi i{background:var(--text-muted,#6b7280)}" +
        ".hscn-tepchip{display:flex;gap:8px;overflow-x:auto;padding:2px 0 10px}.hscn-tepchip button{min-height:var(--sb-nut,41px);min-width:max-content;display:inline-flex;align-items:center;gap:6px;padding:0 12px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,inherit);font-size:13px}" +
        ".hscn-tepchip button.chon{border-color:var(--primary-color);color:var(--primary-color);background:var(--primary-subtle,var(--primary-color-soft))}.hscn-tepchip .dem{font-size:12px;font-weight:700;padding:0 6px;border-radius:10px;background:var(--bg-body,#f3f4f6)}" +
        ".hscn-nutxem{min-width:32px;min-height:32px;display:inline-flex;align-items:center;justify-content:center;gap:4px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:transparent;color:var(--primary-color);padding:0 8px}.hscn-nutlink{text-decoration:none}" +
        ".hscn-nutthem{margin-left:auto}" +
        ".hscn-nhan-tt{display:inline-block;font-size:12px;font-weight:600;padding:2px 10px;border-radius:12px;white-space:nowrap}" +
        ".hscn-nhan-tt.ok{background:var(--color-success-bg,var(--success-bg));color:var(--color-success-text,var(--color-success))}.hscn-nhan-tt.het{background:var(--bg-body,#f3f4f6);color:var(--text-muted,#6b7280)}" +
        ".hscn-nhan-tt.lich{background:var(--primary-subtle,var(--primary-color-soft));color:var(--primary-color)}.hscn-nhan-tt.canh{background:var(--color-warning-bg,var(--warning-bg));color:var(--color-warning-text,var(--warning-color))}" +
        ".hscn-nutxem{min-width:36px;min-height:34px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color);cursor:pointer}" +
        ".hscn-ghichu{display:flex;gap:10px;align-items:flex-start;padding:10px 14px;border-radius:var(--sb-bo-khung,10px);background:var(--primary-subtle,var(--primary-color-soft));font-size:13px;color:var(--text-color,#374151)}.hscn-ghichu>i{color:var(--primary-color);margin-top:2px}" +
        ".hscn-rong.nho{min-height:160px}.hscn-khoi [data-hscn-ls]{padding:0 14px}" +
        ".hscn-lt{border-left-color:var(--primary-color)}.hscn-lt.thuong{border-left-color:var(--color-warning,var(--warning-color))}.hscn-lt.tang{border-left-color:var(--color-success,var(--success-color))}" +
        "@media (max-width:1199.98px){.hscn-dau{grid-template-columns:auto minmax(0,1fr) auto}.hscn-lienhe{grid-column:2/-1;padding-left:0;border-left:0;grid-template-columns:repeat(3,minmax(0,1fr))}.hscn-4o{grid-template-columns:repeat(2,minmax(0,1fr))}}" +
        "@media (max-width:767.98px){.hscn-dau{grid-template-columns:auto minmax(0,1fr);padding:12px;gap:8px 12px}.hscn-anhkhung .hscn-anh{width:72px;height:72px;font-size:26px}" +
        ".hscn-lienhe{grid-column:1/-1;grid-template-columns:1fr;gap:8px}.hscn-nut{grid-column:1/-1;flex-direction:row;flex-wrap:wrap}.hscn-nut .btn{flex:1 1 auto}.hscn-4o{grid-template-columns:1fr 1fr;gap:8px}.hscn-o{padding:10px;gap:8px}.hscn-o .ic{width:36px;height:36px;font-size:16px}" +
        ".hscn-ten .p{display:block;line-height:1.5}.hscn-ten .p>i{margin-right:6px}.hscn-ten .dv{display:block;white-space:normal}.hscn-ten .hang b{font-size:17px}" +
        ".hscn-o b{font-size:15px;white-space:normal}.hscn-luoi{grid-template-columns:1fr}.hscn-tabs button{flex:0 0 auto}.hscn-khoi .hscn-dong{grid-template-columns:minmax(0,42%) 1fr 24px;padding:6px 12px}" +
        ".hscn-khoi .hscn-dong .hscn-nhan{grid-column:auto}.hscn-bang{font-size:12.5px}}";
    function napCss() { if (!document.getElementById("sbHscnCss")) $("<style id='sbHscnCss'>").text(CSS).appendTo("head"); }

    function hop(tieuDe, html) {
        napCss();
        var $n = $("<div class='hscn-nen' role='dialog' aria-modal='true'><div class='hscn-hop'><header><b></b><button type='button' aria-label='Đóng' title='Đóng (Esc)'>✕</button></header><div class='than'></div></div></div>").appendTo("body");
        $n.find("header b").text(tieuDe); $n.find(".than").html(html);
        function dong() { $n.remove(); $(document).off("keydown.hscnhop"); }
        $n.on("click", function (e) { if (e.target === $n[0]) dong(); });
        $n.find("header button").on("click", dong);
        $(document).on("keydown.hscnhop", function (e) { if (e.key === "Escape") dong(); });
        $n.dong = dong;
        return $n;
    }

    /* ---------------- Hồ sơ của tôi ---------------- */
    function mount(el, o) {
        napCss();
        /* 13/12/2026 — o.nhanSuId: DẠNG XEM MỚI HỒ SƠ NHÂN SỰ cho người bất kỳ (popup Xem / Xem nhanh, quyền màn «Thông tin nhân sự»):
           cùng bố cục, dữ liệu qua lệnh Quản lý nhanh sẵn có (nsn-doc / nsn-danhmuc / nsn-luu / nsn-lichsu / nsn-phuchoi) + nsn-hoso-luong;
           sửa tại chỗ khi có quyền Cập nhật (trường ChoSua), BE kiểm thật. o.doiDang(): nút chuyển về dạng profile cũ. */
        o = o || {};
        var NS = o.nhanSuId || null, Q = { sua: false, luong: false }, DOIDANG = o.doiDang || null;
        var $k = $(el).addClass("hscn" + (NS ? " hscn-ns" : "")).html("<div class='hscn-rong'>Đang tải hồ sơ…</div>");
        var st = { d: null, dm: {}, mo: null, tim: "", chua: false, dong: {}, tab: o.tab || "chung", sua: false, suaKhoi: {}, tepNhom: "" };
        var nguon = NS ? {
            doc: function () {
                return $.when(nsn("doc", { Id: NS }), nsn("danhmuc"), $.ajax({ url: "/Home/QuyenChiTiet", data: { ds: "thongtinnhansucontroller" }, dataType: "json" }).then(function (r) { return r; }, function () { return $.Deferred().resolve({}); }))
                    .then(function (d, dm, q) {
                        var qq = ((q && q.Data) || {}).thongtinnhansucontroller || {}; Q.sua = !!qq.CapNhat;
                        var ten = {}; ((dm && dm.GiaTri) || []).forEach(function (x) { ten[x.Nguon + "|" + String(x.Value).toUpperCase()] = x.Text; });
                        var tr = (d.Truong || []).map(function (t) {
                            return $.extend({}, t, { CaNhanSua: Q.sua && t.ChoSua ? 1 : 0, GiaTriText: t.Kieu === "chon" && t.GiaTri != null ? ten[t.Nguon + "|" + String(t.GiaTri).toUpperCase()] || "" : "" });
                        });
                        var gt = function (c) { var t = tr.filter(function (x) { return x.Cot === c; })[0]; return t ? (t.GiaTriText || t.GiaTri) : null; };
                        var ns = d.NhanSu || {};
                        return { HoSo: { Id: ns.Id || NS, MaNhanSu: ns.MaNhanSu, HoTen: ns.HoTen, HinhAnh: ns.HinhAnh, DonVi: ns.DonVi, PhongBan: ns.PhongBan, ChucVu: gt("ChucVuId"),
                                         NgayVaoCty: gt("NgayVaoCty"), IsActived: ns.IsActived, UserName: ns.UserName },
                                 Truong: tr, DanhMuc: (dm && dm.GiaTri) || [] };
                    });
            },
            luong: function () { return nsn("hoso-luong", { Id: NS }); },
            luu: function (t, v) { return nsn("luu", { Id: NS, Cot: t.Cot, GiaTri: v }); },
            lichsu: function () {
                return nsn("lichsu", { Id: NS }).then(function (ds) {
                    return (ds || []).map(function (x) { return { Id: x.Id, Cot: x.Cot, Nhan: x.Nhan, Kieu: x.Kieu, GiaTriCu: x.GiaTriCu, GiaTriMoi: x.GiaTriMoi, GhiChu: x.GhiChu, Nguoi: x.NguoiSua, Ngay: x.NgaySua, DaPhucHoi: x.DaPhucHoi, ChoPhucHoi: Q.sua && !x.DaPhucHoi }; });
                });
            },
            phuchoi: function (id) { return nsn("phuchoi", { LsId: id }); }
        } : {
            doc: function () { return api("doc"); },
            luong: function () { return api("luong"); },
            luu: function (t, v) { return api("luu", { Cot: t.Cot, GiaTri: v }); },
            lichsu: function () { return api("lichsu"); },
            phuchoi: function (id) { return api("phuchoi", { LsId: id }); }
        };

        function tai() {
            return nguon.doc().then(function (d) {
                st.d = d; st.dm = {};
                (d.DanhMuc || []).forEach(function (x) { (st.dm[x.Nguon] = st.dm[x.Nguon] || []).push(x); });
                ve();
            }, function (m) {
                $k.html("<div class='hscn-rong'><div><i class='fas fa-user-slash fa-2x mb-2' aria-hidden='true'></i><br>" + esc(m) + "</div></div>");
            });
        }

        /* 11/12/2026 «Mô tả smartbee» NS-2: Tổng lương tháng gần nhất · Thưởng năm · Ngày tăng lương kế tiếp — chỉ số của chính mình */
        function giauSo() { try { return localStorage.getItem("sbHscnGiauSo") === "1"; } catch (e) { return false; } }
        function tien(n) { return Number(n || 0).toLocaleString("vi-VN") + " đ"; }
        function veLuong() {
            var l = st.luong;
            if (l === undefined || l === null) return "<div class='hscn-lt'><small>Đang tải số lương…</small></div>";
            if (l.loi || !l.CoHoSo) return "";
            var anLuong = NS && !l.XemLuongThuc;   // 13/12: xem hồ sơ người khác — tiền thực nhận + thưởng chỉ khi có quyền lương (SP tự ẩn)
            var giau = giauSo(), the = function (k, nhan, gt, phu, nut) {
                return "<div class='hscn-lt " + k + "'><div class='an'><small>" + nhan + "</small>" + (nut || "") + "</div><b>" + gt + "</b>" + (phu ? "<span class='p'>" + phu + "</span>" : "") + "</div>";
            };
            var nutAn = nutGiau();
            var h = "";
            if (anLuong) { /* bỏ 2 thẻ tiền */ }
            else if (l.LuongTong != null) {
                var ss = l.LuongThangTruoc != null && Number(l.LuongThangTruoc) > 0 ? Number(l.LuongTong) - Number(l.LuongThangTruoc) : null;
                var chiTiet = [l.LuongKhoan ? "khoán " + tien(l.LuongKhoan) : "", l.LuongThoiVu ? "thời vụ " + tien(l.LuongThoiVu) : ""].filter(Boolean).join(" · ");
                h += the("", "Tổng lương / tháng (gần nhất)", "<span class='so-tien'>" + tien(l.LuongTong) + "</span>",
                    "Tháng " + l.LuongThang + "/" + l.LuongNam + (ss ? " · <span class='so-tien " + (ss > 0 ? "len'>▲ " : "xuong'>▼ ") + tien(Math.abs(ss)) + "</span> so với tháng trước" : "") + (chiTiet ? "<br><span class='so-tien'>" + chiTiet + "</span>" : ""), nutAn);
            } else h += the("", "Tổng lương / tháng (gần nhất)", "Chưa có", "chưa có tháng lương đã duyệt / đã chi", nutAn);
            if (anLuong) { }
            else if (l.ThuongDaChot) h += the("thuong", "Tổng thưởng kế hoạch năm " + l.ThuongNamNay, "<span class='so-tien'>" + tien(l.ThuongTien) + "</span>", "đã chốt · thưởng theo điểm tích luỹ + chuyên cần");
            else h += the("thuong", "Tổng thưởng kế hoạch năm " + l.ThuongNamNay, "Chưa chốt", l.ThuongNamChot ? "năm " + l.ThuongNamChot + ": <span class='so-tien'>" + tien(l.ThuongTien) + "</span>" : "số tiền hiện khi thưởng năm được chốt");
            var nguon = { LICH: "đã lên lịch: bậc " + esc(l.BacKeTiep || ""), DUKIEN: "theo quá trình lương", NIENHAN: "dự kiến theo niên hạn 36 tháng" };
            if (l.NgayTangLuong) h += the("tang", "Ngày tăng lương kế tiếp", ngayVi(l.NgayTangLuong), (nguon[l.NguonTangLuong] || "") + (l.BacHienTai ? " · bậc hiện tại " + esc(l.BacHienTai) : ""));
            else h += the("tang", "Ngày tăng lương kế tiếp", l.NguonTangLuong === "BACCUOI" ? "Đã bậc cuối" : "Chưa có", l.BacHienTai ? "bậc hiện tại " + esc(l.BacHienTai) : "chưa có quá trình bậc lương");
            return h;
        }
        function nutGiau() {
            var giau = giauSo();
            return "<button type='button' class='hscn-giau' data-hscn='giau' title='" + (giau ? "Hiện số tiền" : "Che số tiền (khi dùng chung màn hình)") + "' aria-label='" + (giau ? "Hiện số tiền" : "Che số tiền") + "'><i class='far " + (giau ? "fa-eye" : "fa-eye-slash") + "' aria-hidden='true'></i></button>";
        }
        function coGt(t) { return t.GiaTri != null && t.GiaTri !== ""; }

        /* ---- 11/12/2026 chiều — bố cục theo «Mô tả smartbee» hình 33–34 (Thông tin cá nhân · Quá trình công tác & Lương) ----
           đầu hồ sơ (ảnh + QR · tên/mã · trạng thái · chức vụ | nhóm · phòng ban · ngày vào | thâm niên · liên hệ · «Cập nhật thông tin»)
           → 4 thẻ (Lương hiện hưởng · Lương đóng BH · Hợp đồng · Trình độ) → 6 tab. Màu theo biến theme. */
        var TAB = [["chung", "far fa-user", "Thông tin chung"], ["quatrinh", "far fa-briefcase", "Quá trình công tác & Lương"], ["hopdong", "far fa-file-signature", "Hợp đồng"],
            ["thue", "far fa-shield-check", "Thuế & Bảo hiểm"], ["tep", "far fa-paperclip", "Hồ sơ đính kèm"], ["hs", "far fa-chart-line", "Đánh giá & Năng lực theo thời gian"], ["vd", "far fa-award", "Vinh danh"], ["ls", "far fa-history", "Lịch sử cập nhật"]];
        var KHOI = [
            { k: "canhan", ic: "far fa-user", ten: "Thông tin cá nhân", cot: ["HoTen", "GioiTinhId", "NgaySinh", "CCCD", "NgayCap", "NoiCap", "QuocTichId", "DanTocId", "TinhTrangHonNhan"] },
            { k: "congviec", ic: "far fa-briefcase", ten: "Thông tin công việc", cot: ["PhongBanId", "ChucVuId", "ChucDanhId", "LoaiNhanVienId", "NgayVaoCty", "DonViId", "SoTruongCongTac"] },
            { k: "taikhoan", ic: "far fa-credit-card", ten: "Thông tin tài khoản nhận lương", cot: ["NganHang", "SoTaiKhoan", "ChuTaiKhoan", "ChiNhanh"] },
            { k: "bosung", ic: "far fa-info-circle", ten: "Thông tin bổ sung", cot: ["TrinhDoChuyenMonId", "TrinhDoHocVanId", "ChuyenMonNghiepVu", "NgoaiNgu", "TinHoc"] }];
        var COT_THUE = ["MaSoThueCaNhan", "MaSoBHXH", "NgayCapSoBHXH"];
        function json(v) { if (!v) return []; if (typeof v !== "string") return v; try { return JSON.parse(v) || []; } catch (e) { return []; } }
        function truong(cot) { return (st.d.Truong || []).filter(function (t) { return t.Cot === cot; })[0]; }
        function gtText(cot) { var t = truong(cot); if (!t) return ""; var v = hien(t, t.GiaTri, t.GiaTriText); return /^[0-9a-f]{8}-[0-9a-f]{4}-/i.test(v) ? "" : v; }
        function thangGiua(a, b) { var x = new Date(a), y = b ? new Date(b) : new Date(); if (isNaN(x) || isNaN(y) || y < x) return null; return (y.getFullYear() - x.getFullYear()) * 12 + y.getMonth() - x.getMonth() - (y.getDate() < x.getDate() ? 1 : 0); }
        function thamNien(a, b) { var m = thangGiua(a, b); if (m == null) return ""; var n = Math.floor(m / 12), t = m % 12; return (n ? n + " năm " : "") + (t || !n ? t + " tháng" : "").trim(); }
        function hinhThucLuong() {   // «Theo tháng / theo ngày / khoán» suy từ loại nhân viên (LoaiNhanVienId), không phải chuyển khoản / tiền mặt
            var t = truong("LoaiNhanVienId"), v = t ? String(t.GiaTri || "") : "";
            return { "7": "Theo ngày", "8": "Khoán tháng", "3": "Khoán (CTV)", "9": "Thời vụ" }[v] || (v ? "Theo tháng" : "");
        }
        function hdHienTai() {
            var ds = json((st.luong || {}).HopDong), nay = new Date().toISOString().slice(0, 10);
            return ds.filter(function (h) { return (!h.TuNgay || h.TuNgay <= nay) && (!h.DenNgay || h.DenNgay >= nay); })[0] || ds[0] || null;
        }
        function dongPhu(nhan, gt) { return "<div class='hscn-dong khoa phu'><div class='hscn-nhan'>" + esc(nhan) + "</div><div class='hscn-gt'>" + (gt || "<span class='trong'>—</span>") + "</div><div class='hscn-icon khoa'></div></div>"; }
        function khoi(k, ic, ten, than, sua, them) {
            return "<section class='hscn-khoi" + (st.suaKhoi[k] ? " dangsua" : "") + "' data-khoi='" + k + "'><h6><i class='" + ic + "' aria-hidden='true'></i>" + esc(ten) + (them || "") +
                (sua ? "<button type='button' class='hscn-nutsua' data-suakhoi='" + k + "'><i class='far " + (st.suaKhoi[k] ? "fa-check" : "fa-pen") + "' aria-hidden='true'></i>" + (st.suaKhoi[k] ? "Xong" : "Chỉnh sửa") + "</button>" : "") +
                "</h6><div class='ds'>" + than + "</div></section>";
        }
        function cacDong(cots) { return cots.map(function (c) { var t = truong(c); return t ? dong(t) : ""; }).join(""); }
        function coSuaKhoi(cots) { return cots.some(function (c) { var t = truong(c); return t && t.CaNhanSua > 0; }); }

        function ttHtml() {   // 13/12: trạng thái theo hồ sơ (IsActived) — «Hồ sơ của tôi» luôn đang làm
            var h = (st.d && st.d.HoSo) || {}, nghi = NS && (h.IsActived === false || h.IsActived === 0 || h.IsActived === "False");
            return nghi ? "<span class='hscn-tt nghi'><i></i>Ngừng làm việc</span>" : "<span class='hscn-tt'><i></i>Đang làm việc</span>";
        }
        function veDau() {
            var h = st.d.HoSo || {}, ten = h.HoTen || "", chu = ten.trim().split(/\s+/).pop() || "?", l = st.luong || {};
            var anh = h.HinhAnh ? "<img class='hscn-anh' alt='' src='" + esc(/^https?:|^\//.test(h.HinhAnh) ? h.HinhAnh : ((window.sbTepFE || ((window.sbMayTep || "") + "/")) + String(h.HinhAnh).replace(/^\/+/, ""))) + "' onerror=\"this.outerHTML='<div class=hscn-anh>" + esc(chu.charAt(0)) + "</div>'\">" : "<div class='hscn-anh'>" + esc(chu.charAt(0)) + "</div>";
            var qr = window.SBChamNhanh && SBChamNhanh.qrNguoi ? SBChamNhanh.qrNguoi(h.Id, null, "lon") : "";
            var chucVu = h.ChucVu || gtText("ChucVuId") || gtText("ChucDanhId"), nhom = gtText("LoaiNhanVienId"), ma = (h.MaNhanSu || "").match(/^NS0\d/);
            var dc = gtText("NoiOHienTai") || gtText("NoiTamTru") || gtText("ThuongTru"), sdt = gtText("SoDienThoai"), mail = gtText("Email");
            var suaDuoc = (st.d.Truong || []).filter(function (t) { return NS ? true : t.CaNhanSua > 0; }), daCo = suaDuoc.filter(coGt).length, pt = suaDuoc.length ? Math.round(daCo * 100 / suaDuoc.length) : 100;
            var tn = thamNien(h.NgayVaoCty);
            var html = "<div class='hscn-dau'><div class='hscn-anhkhung'>" + anh + (qr ? "<div class='hscn-qr'>" + qr + "</div>" : "") + "</div>" +
                "<div class='hscn-ten'><div class='hang'><b>" + esc(ten) + (h.MaNhanSu ? " <span class='ma'>(" + esc(h.MaNhanSu) + ")</span>" : "") + "</b>" + ttHtml() +
                (h.SoChoDuyet ? "<span class='hscn-the cho'>" + h.SoChoDuyet + " chờ duyệt</span>" : "") + "</div>" +
                "<div class='p'><i class='far fa-id-badge' aria-hidden='true'></i>" + esc(chucVu || "Chưa gán chức vụ") + (nhom ? "<span class='gach'>|</span>" + esc((ma ? ma[0] + " – " : "") + nhom) : "") + "</div>" +
                "<div class='p'><i class='far fa-sitemap' aria-hidden='true'></i>" + esc(h.PhongBan || "Chưa gán phòng ban") + (h.DonVi ? "<span class='gach'>|</span><span class='dv' title='" + esc(h.DonVi) + "'>" + esc(h.DonVi.trim()) + "</span>" : "") + "</div>" +
                "<div class='p'><i class='far fa-calendar-alt' aria-hidden='true'></i>Ngày vào làm: " + esc(ngayVi(h.NgayVaoCty) || "—") + (tn ? "<span class='gach'>|</span>Thâm niên: " + esc(tn) : "") + "</div></div>" +
                "<div class='hscn-lienhe'>" +
                "<div><i class='far fa-phone' aria-hidden='true'></i>" + (sdt ? "<a href='tel:" + esc(sdt) + "'>" + esc(sdt) + "</a>" + (window.sbZaloSo && window.sbZaloSo.nut ? window.sbZaloSo.nut(sdt) : "") : "<span class='trong'>Chưa có số điện thoại</span>") + "</div>" +
                "<div><i class='far fa-envelope' aria-hidden='true'></i>" + (mail ? "<a href='mailto:" + esc(mail) + "'>" + esc(mail) + "</a>" : "<span class='trong'>Chưa có email</span>") + "</div>" +
                "<div><i class='far fa-map-marker-alt' aria-hidden='true'></i>" + (dc ? "<span title='" + esc(dc) + "'>" + esc(dc) + "</span>" : "<span class='trong'>Chưa có địa chỉ</span>") + "</div></div>" +
                "<div class='hscn-nut'>" + (!NS || Q.sua ? "<button type='button' class='btn hscn-nutchinh' data-hscn='capnhat'><i class='far fa-pen mr-1' aria-hidden='true'></i>" + (st.sua ? "Xong cập nhật" : "Cập nhật thông tin") + "</button>" : "") +
                (NS && Q.sua && window.showModal ? "<button type='button' class='btn' data-hscn='suaday'><i class='far fa-edit mr-1' aria-hidden='true'></i>Sửa đầy đủ</button>" : "") +
                (NS && DOIDANG ? "<button type='button' class='btn' data-hscn='dangcu' title='Chuyển về dạng hồ sơ kiểu CV (nhớ theo tài khoản)'><i class='far fa-id-card mr-1' aria-hidden='true'></i>Dạng hồ sơ cũ</button>" : "") +
                (!NS && window.XemThongTinCaNhan ? "<button type='button' class='btn' data-hscn='xem'><i class='far fa-id-card mr-1' aria-hidden='true'></i>Xem đầy đủ</button>" : "") + "</div>" +
                "<div class='hscn-tiendo'><span>Đã có <b>" + daCo + "/" + suaDuoc.length + "</b> " + (NS ? "trường hồ sơ đã nhập" : "thông tin bạn tự cập nhật được") + "</span><span class='thanh'><i style='width:" + pt + "%'></i></span></div></div>";
            // 4 thẻ — số lương chỉ của chính mình, che được (nhớ trên máy)
            var hd = hdHienTai(), conT = hd && hd.DenNgay ? thangGiua(new Date().toISOString().slice(0, 10), hd.DenNgay) : null;
            var tdo = gtText("TrinhDoChuyenMonId"), cm = gtText("ChuyenMonNghiepVu");
            var o = function (k, ic, nhan, gt, phu, nut) { return "<div class='hscn-o " + k + "'><span class='ic'><i class='" + ic + "' aria-hidden='true'></i></span><div><div class='an'><small>" + nhan + "</small>" + (nut || "") + "</div><b>" + gt + "</b>" + (phu ? "<span class='p'>" + phu + "</span>" : "") + "</div></div>"; };
            var chuaTai = st.luong == null;
            html += "<div class='hscn-4o'>" +
                o("luong", "fas fa-coins", "Lương hiện hưởng", chuaTai ? "…" : l.LuongHienHuong != null ? "<span class='so-tien'>" + tien(l.LuongHienHuong) + "</span><small>/tháng</small>" : "Chưa có", chuaTai ? "" : hinhThucLuong() ? "trả " + hinhThucLuong().toLowerCase() : "", nutGiau()) +
                o("bh", "fas fa-shield-alt", "Lương đóng BH", chuaTai ? "…" : l.LuongDongBH != null ? "<span class='so-tien'>" + tien(l.LuongDongBH) + "</span><small>/tháng</small>" : "Chưa có", l.BacHienTai ? "bậc " + esc(l.BacHienTai) + (l.HeSoHienTai ? " · hệ số " + Number(l.HeSoHienTai).toLocaleString("vi-VN") : "") : "") +
                o("hd", "fas fa-file-contract", "Hợp đồng", chuaTai ? "…" : !hd ? "Chưa có" : !hd.DenNgay ? "Không thời hạn" : conT == null || conT < 0 ? "Đã hết hạn" : conT === 0 ? "Còn dưới 1 tháng" : "Còn " + conT + " tháng",
                    hd ? esc((hd.Loai ? hd.Loai + " · " : "") + ngayVi(hd.TuNgay) + (hd.DenNgay ? " – " + ngayVi(hd.DenNgay) : "")) : "") +
                o("td", "fas fa-graduation-cap", "Trình độ", esc(tdo || "Chưa có"), esc(cm)) + "</div>";
            return html;
        }
        function veTabChung() {
            var daDung = {}, h = "<div class='hscn-luoi'>", hd = hdHienTai(), tttl = { "1": "Chuyển khoản", "2": "Tiền mặt" }[String((st.luong || {}).HinhThucTraLuong || "")];
            KHOI.forEach(function (k) {
                k.cot.forEach(function (c) { daDung[c] = 1; });
                var than = cacDong(k.cot);
                if (k.k === "congviec") than += dongPhu("Hình thức trả lương", esc(hinhThucLuong())) + dongPhu("Trạng thái", ttHtml());
                if (k.k === "taikhoan") than += dongPhu("Hình thức nhận lương", esc(tttl || ""));
                if (k.k === "bosung") than += dongPhu("Ngày ký HĐ hiện tại", esc(hd ? ngayVi(hd.NgayKy || hd.TuNgay) : "")) + dongPhu("Ngày hết hạn HĐ", esc(hd ? (hd.DenNgay ? ngayVi(hd.DenNgay) : "Không thời hạn") : ""));
                h += khoi(k.k, k.ic, k.ten, than, coSuaKhoi(k.cot));
            });
            h += "</div>";
            // các trường còn lại (liên hệ, định danh khác, chính trị – xã hội, sức khoẻ…) — không bỏ trường nào
            COT_THUE.forEach(function (c) { daDung[c] = 1; }); daDung.MaNhanSu = 1;
            var nhom = {}, thuTu = [];
            (st.d.Truong || []).forEach(function (t) { if (daDung[t.Cot]) return; if (!nhom[t.Nhom]) { nhom[t.Nhom] = []; thuTu.push(t.Nhom); } nhom[t.Nhom].push(t); });
            if (thuTu.length) {
                h += "<div class='hscn-khac'><div class='tieude'><i class='far fa-layer-group' aria-hidden='true'></i>Thông tin khác</div>";
                thuTu.forEach(function (n) {
                    var ds = nhom[n], sua = ds.some(function (t) { return t.CaNhanSua > 0; }), dong_ = st.dong[n] != null ? st.dong[n] : true;
                    var so = sua ? ds.filter(function (t) { return t.CaNhanSua > 0 && coGt(t); }).length + "/" + ds.filter(function (t) { return t.CaNhanSua > 0; }).length : "chỉ xem";
                    h += "<section class='hscn-nhom" + (dong_ ? " dong" : "") + "' data-nhom='" + esc(n) + "'><h6 role='button' tabindex='0' aria-expanded='" + !dong_ + "'><i class='fas fa-chevron-down' aria-hidden='true'></i>" + esc(String(n).replace(/^\d+\|/, "")) + "<span class='so'>" + so + "</span></h6><div class='ds dangsua'>";
                    ds.forEach(function (t) { h += dong(t); });
                    h += "</div></section>";
                });
                h += "</div>";
            }
            return h;
        }
        function veTabQuaTrinh() {
            var l = st.luong || {}, ds = json(l.QuaTrinh), h0 = st.d.HoSo || {}, pc = l.PhuCapHienTai, ht = hinhThucLuong();
            var tt = { HIENHANH: ["ok", "Hiện hành"], HET: ["het", "Hết hiệu lực"], LICH: ["lich", "Đã lên lịch"] };
            var h = "<div class='hscn-luong' data-hscn-luong>" + veLuong() + "</div>";
            var bang = !ds.length ? "<div class='hscn-rong nho'>Chưa có quá trình công tác / bậc lương — phòng Nhân sự cập nhật ở Hồ sơ nhân sự › Bậc lương.</div>" :
                "<div class='hscn-cuon'><table class='hscn-bang'><thead><tr><th>#</th><th>Từ ngày</th><th>Đến ngày</th><th>Phòng ban</th><th>Chức danh / Vị trí</th><th>Hình thức<br>trả lương</th>" +
                "<th class='so'>Mức lương cơ bản<br><small>(đ/tháng)</small></th><th class='so'>Phụ cấp<br><small>(đ/tháng)</small></th><th>Ngày vào – Thâm niên<br><small>(tính tới cuối giai đoạn)</small></th><th>Căn cứ / Quyết định</th><th>Trạng thái</th><th>Thao tác</th></tr></thead><tbody>" +
                ds.map(function (r, i) {
                    var t = tt[r.TrangThai] || ["het", r.TrangThai || ""], hien_ = r.TrangThai === "HIENHANH";
                    return "<tr class='" + (hien_ ? "hien" : "") + "'><td>" + (ds.length - i) + "</td><td>" + esc(ngayVi(r.TuNgay)) + "</td><td>" + (r.DenNgay ? esc(ngayVi(r.DenNgay)) : "<span class='hscn-nhan-tt ok'>Hiện tại</span>") + "</td>" +
                        "<td>" + esc(r.PhongBan || h0.PhongBan || "—") + "</td><td>" + esc(r.ChucDanh || "—") + "</td><td>" + esc(ht || "—") + "</td>" +
                        "<td class='so'><b class='so-tien'>" + (r.LuongCB != null ? Number(r.LuongCB).toLocaleString("vi-VN") : "—") + "</b></td>" +
                        "<td class='so'><span class='so-tien'>" + (hien_ && pc != null ? Number(pc).toLocaleString("vi-VN") : "—") + "</span></td>" +
                        "<td>" + esc(ngayVi(h0.NgayVaoCty) || "—") + (h0.NgayVaoCty ? " –<br>" + esc(thamNien(h0.NgayVaoCty, r.DenNgay)) : "") + "</td>" +
                        "<td class='cancu'><i class='far fa-file-alt' aria-hidden='true'></i><span title='" + esc(r.CanCu || "") + "'>" + esc(r.CanCu || "—") + "</span></td>" +
                        "<td><span class='hscn-nhan-tt " + t[0] + "'>" + t[1] + "</span></td>" +
                        "<td class='giua'><button type='button' class='hscn-nutxem' data-qt='" + i + "' title='Xem chi tiết giai đoạn' aria-label='Xem chi tiết giai đoạn'><i class='far fa-eye' aria-hidden='true'></i></button></td></tr>";
                }).join("") + "</tbody></table></div>";
            h += khoi("quatrinh", "far fa-briefcase", "Quá trình công tác, mức lương và phụ cấp", bang, false,
                NS && Q.sua && window.showModal ? "<button type='button' class='hscn-nutsua hscn-nutthem' data-hscn='suaday' title='Mở hồ sơ để thêm giai đoạn ở mục Bậc lương'><i class='far fa-plus' aria-hidden='true'></i>Thêm giai đoạn</button>" : "") +
                "<div class='hscn-ghichu'><i class='far fa-info-circle' aria-hidden='true'></i><div>Mỗi giai đoạn phản ánh chức danh, mức lương, phụ cấp và mức lương đóng bảo hiểm theo thời gian hiệu lực. " +
                "Mức lương cơ bản theo quá trình thâm niên; lương đóng BH = hệ số × lương tối thiểu vùng. Các quyết định, phụ lục được lưu tại tab Hợp đồng hoặc Hồ sơ đính kèm; phòng Nhân sự thêm / sửa giai đoạn" + (NS && Q.sua ? " (nút «Thêm giai đoạn» mở hồ sơ ở mục Bậc lương)" : "") + ".</div></div>";
            return h;
        }
        /* 13/12/2026 — 3 tab Hợp đồng · Thuế & Bảo hiểm · Hồ sơ đính kèm thiết kế lại theo cùng mẫu tab Quá trình (ô số + bảng + ghi chú) */
        function so(v) { return v != null && v !== "" ? Number(v).toLocaleString("vi-VN") : "—"; }
        function o4(k, ic, nhan, gt, phu) { return "<div class='hscn-o " + k + "'><span class='ic'><i class='" + ic + "' aria-hidden='true'></i></span><div><div class='an'><small>" + nhan + "</small></div><b>" + gt + "</b>" + (phu ? "<span class='p'>" + phu + "</span>" : "") + "</div></div>"; }
        function nutTep(loai, id, ten, soTep) {   // 📎 mở hộp tệp sẵn có (SBKT.dinhKem) — chỉ khi xem bằng quyền Thông tin nhân sự
            if (!NS || !id) return soTep ? "<i class='far fa-paperclip' aria-hidden='true'></i> " + soTep : "—";
            return "<button type='button' class='hscn-nutxem' data-dk='" + loai + "' data-dkid='" + esc(id) + "' data-dkten='" + esc(ten || "") + "' title='Tệp đính kèm' aria-label='Tệp đính kèm'><i class='far fa-paperclip' aria-hidden='true'></i>" + (soTep ? " " + soTep : "") + "</button>";
        }
        function veTabHopDong() {
            var l = st.luong || {}, ds = json(l.HopDong), pl = json(l.PhuLuc), nay = new Date().toISOString().slice(0, 10), hd = hdHienTai();
            var con = hd && hd.DenNgay ? thangGiua(nay, hd.DenNgay) : null;
            var ttHd = function (r) { var c = r.DenNgay ? thangGiua(nay, r.DenNgay) : null; return r.TuNgay && r.TuNgay > nay ? ["lich", "Chưa hiệu lực"] : r.DenNgay && r.DenNgay < nay ? ["het", "Hết hạn"] : c != null && c < 2 ? ["canh", "Sắp hết hạn"] : ["ok", "Còn hiệu lực"]; };
            var plMoi = pl[0];
            var h = "<div class='hscn-4o'>" +
                o4("", "fas fa-file-contract", "Hợp đồng hiện hành", esc(hd ? (hd.Loai || "Hợp đồng lao động") : "Chưa có"), hd ? "Số " + esc(hd.SoHopDong || "—") + (hd.NgayKy ? " · ký " + esc(ngayVi(hd.NgayKy)) : "") : "") +
                o4("hd", "fas fa-hourglass-half", "Thời hạn", !hd ? "—" : !hd.DenNgay ? "Không thời hạn" : con == null || con < 0 ? "Đã hết hạn" : con === 0 ? "Còn dưới 1 tháng" : "Còn " + con + " tháng", hd ? esc(ngayVi(hd.TuNgay) + (hd.DenNgay ? " – " + ngayVi(hd.DenNgay) : " – không thời hạn")) : "") +
                o4("bh", "fas fa-money-check-alt", "Lương hợp đồng", hd && hd.LuongHopDong != null ? "<span class='so-tien'>" + tien(hd.LuongHopDong) + "</span><small>/tháng</small>" : "—", plMoi && plMoi.LuongMoi != null ? "phụ lục mới nhất: <span class='so-tien'>" + tien(plMoi.LuongMoi) + "</span>" : "") +
                o4("td", "fas fa-copy", "Phụ lục hợp đồng", pl.length + " phụ lục", plMoi ? "mới nhất hiệu lực " + esc(ngayVi(plMoi.NgayHieuLuc) || "—") : "chưa có phụ lục") + "</div>";
            var bang = !ds.length ? "<div class='hscn-rong nho'>Chưa có hợp đồng lao động trong hồ sơ.</div>" :
                "<div class='hscn-cuon'><table class='hscn-bang'><thead><tr><th>#</th><th>Số hợp đồng</th><th>Loại hợp đồng</th><th>Ngày ký</th><th>Từ ngày</th><th>Đến ngày</th><th class='so'>Lương hợp đồng<br><small>(đ/tháng)</small></th><th class='giua'>Tệp</th><th>Trạng thái</th></tr></thead><tbody>" +
                ds.map(function (r, i) {
                    var tt = ttHd(r), hien_ = hd && r === hd;
                    return "<tr class='" + (hien_ ? "hien" : "") + "'><td>" + (ds.length - i) + "</td><td><b>" + esc(r.SoHopDong || "—") + "</b></td><td>" + esc(r.Loai || "—") + "</td><td>" + esc(ngayVi(r.NgayKy) || "—") + "</td><td>" + esc(ngayVi(r.TuNgay) || "—") + "</td><td>" + (r.DenNgay ? esc(ngayVi(r.DenNgay)) : "Không thời hạn") + "</td>" +
                        "<td class='so'><b class='so-tien'>" + so(r.LuongHopDong) + "</b></td><td class='giua'>" + nutTep("HDLD", r.Id, "Hợp đồng " + (r.SoHopDong || ""), r.SoTep) + "</td>" +
                        "<td><span class='hscn-nhan-tt " + tt[0] + "'>" + tt[1] + "</span></td></tr>";
                }).join("") + "</tbody></table></div>";
            var bangPl = !pl.length ? "<div class='hscn-rong nho'>Chưa có phụ lục hợp đồng.</div>" :
                "<div class='hscn-cuon'><table class='hscn-bang'><thead><tr><th>Số phụ lục</th><th>Loại</th><th>Ngày ký</th><th>Hiệu lực</th><th>Kết thúc mới</th><th class='so'>Lương mới<br><small>(đ/tháng)</small></th><th>Nội dung</th><th class='giua'>Tệp</th><th>Trạng thái</th></tr></thead><tbody>" +
                pl.map(function (r) {
                    return "<tr><td><b>" + esc(r.SoPhuLuc || "—") + "</b></td><td>" + esc(r.LoaiPhuLuc || "—") + "</td><td>" + esc(ngayVi(r.NgayKy) || "—") + "</td><td>" + esc(ngayVi(r.NgayHieuLuc) || "—") + "</td><td>" + esc(ngayVi(r.NgayKetThucMoi) || "—") + "</td>" +
                        "<td class='so'><span class='so-tien'>" + so(r.LuongMoi) + "</span></td><td class='cancu'><span title='" + esc(r.NoiDung || "") + "'>" + esc(r.NoiDung || "—") + "</span></td><td class='giua'>" + nutTep("PLHD", r.Id, "Phụ lục " + (r.SoPhuLuc || ""), r.SoTep) + "</td>" +
                        "<td><span class='hscn-nhan-tt " + (r.DaApDung ? "ok'>Đã áp dụng" : "lich'>Chưa áp dụng") + "</span></td></tr>";
                }).join("") + "</tbody></table></div>";
            return h + khoi("hopdong", "far fa-file-signature", "Hợp đồng lao động", bang, false) + khoi("phuluc", "far fa-copy", "Phụ lục hợp đồng", bangPl, false) +
                "<div class='hscn-ghichu'><i class='far fa-info-circle' aria-hidden='true'></i><div>Hợp đồng đang hiệu lực được tô nổi; «Sắp hết hạn» khi còn dưới 2 tháng. Phòng Nhân sự lập / gia hạn hợp đồng ở hồ sơ nhân sự › Hợp đồng và phụ lục ở màn Phụ lục hợp đồng; tệp hợp đồng, phụ lục, quyết định xem thêm ở tab Hồ sơ đính kèm.</div></div>";
        }
        function veTabThue() {
            var l = st.luong || {}, npt = json(l.NguoiPhuThuoc), mst = gtText("MaSoThueCaNhan"), bhxh = gtText("MaSoBHXH"), ngBh = gtText("NgayCapSoBHXH"), nay = new Date().toISOString().slice(0, 7);
            var conHl = npt.filter(function (r) { return !r.DenThang || String(r.DenThang) >= nay; }).length;
            var h = "<div class='hscn-4o'>" +
                o4("", "fas fa-receipt", "Mã số thuế cá nhân", esc(mst || "Chưa có"), mst ? "dùng quyết toán thuế TNCN" : "cần bổ sung để giảm trừ / quyết toán") +
                o4("bh", "fas fa-shield-alt", "Số sổ BHXH", esc(bhxh || "Chưa có"), ngBh ? "cấp " + esc(ngBh) : "") +
                o4("hd", "fas fa-hand-holding-usd", "Lương đóng BH", l.LuongDongBH != null ? "<span class='so-tien'>" + tien(l.LuongDongBH) + "</span><small>/tháng</small>" : "Chưa có", l.BacHienTai ? "bậc " + esc(l.BacHienTai) + (l.HeSoHienTai ? " · hệ số " + Number(l.HeSoHienTai).toLocaleString("vi-VN") : "") : "") +
                o4("td", "fas fa-users", "Người phụ thuộc", conHl + " người", npt.length > conHl ? "đã đăng ký " + npt.length + " (còn hiệu lực " + conHl + ")" : "giảm trừ gia cảnh") + "</div>";
            var thanBh = dongPhu("Lương đóng bảo hiểm", l.LuongDongBH != null ? "<span class='so-tien'>" + esc(tien(l.LuongDongBH)) + "</span> /tháng" : "") +
                dongPhu("Bậc · hệ số lương", esc((l.BacHienTai || "—") + (l.HeSoHienTai ? " · " + Number(l.HeSoHienTai).toLocaleString("vi-VN") : ""))) +
                dongPhu("Áp dụng từ", esc(ngayVi(l.BacTuNgay) || "")) + dongPhu("Ngày tăng lương kế tiếp", esc(ngayVi(l.NgayTangLuong) || (l.NguonTangLuong === "BACCUOI" ? "Đã bậc cuối" : "")));
            var bang = !npt.length ? "<div class='hscn-rong nho'>Chưa đăng ký người phụ thuộc — " + (NS ? "thêm ở hồ sơ nhân sự › Thuế TNCN." : "liên hệ phòng Nhân sự để đăng ký giảm trừ gia cảnh.") + "</div>" :
                "<div class='hscn-cuon'><table class='hscn-bang'><thead><tr><th>Họ tên</th><th>Quan hệ</th><th>Ngày sinh</th><th>MST người phụ thuộc</th><th>Số giấy tờ</th><th>Từ tháng</th><th>Đến tháng</th><th>Trạng thái</th></tr></thead><tbody>" +
                npt.map(function (r) {
                    var hl = !r.DenThang || String(r.DenThang) >= nay;
                    return "<tr><td><b>" + esc(r.HoTen) + "</b></td><td>" + esc(r.QuanHe || "—") + "</td><td>" + esc(ngayVi(r.NgaySinh) || "—") + "</td><td>" + esc(r.MaSoThue || "—") + "</td><td>" + esc(r.SoGiayTo || "—") + "</td><td>" + esc(r.TuThang || "—") + "</td><td>" + esc(r.DenThang || "—") + "</td>" +
                        "<td><span class='hscn-nhan-tt " + (hl ? "ok'>Còn giảm trừ" : "het'>Hết giảm trừ") + "</span></td></tr>";
                }).join("") + "</tbody></table></div>";
            return h + "<div class='hscn-luoi'>" + khoi("thue", "far fa-shield-check", "Mã số thuế & bảo hiểm", cacDong(COT_THUE), coSuaKhoi(COT_THUE)) + khoi("bhinfo", "far fa-hand-holding-heart", "Căn cứ đóng bảo hiểm", thanBh, false) + "</div>" +
                khoi("npt", "far fa-users", "Người phụ thuộc (giảm trừ gia cảnh)", bang, false) +
                "<div class='hscn-ghichu'><i class='far fa-info-circle' aria-hidden='true'></i><div>Lương đóng BH = hệ số × lương tối thiểu vùng theo quá trình bậc lương. Thuế TNCN tính theo bảng lương tháng (giảm trừ bản thân + người phụ thuộc còn hiệu lực); tỷ lệ đóng bảo hiểm theo cấu hình Sổ lương.</div></div>" +
                /* 13/12/2026 Kế hoạch tài chính Đợt C: lối vào Kế hoạch cá nhân (sbAnKhongQuyen tự ẩn khi không có quyền) */
                (NS ? "" : "<div class='hscn-ghichu'><i class='far fa-user-chart' aria-hidden='true'></i><div>Kế hoạch thu nhập năm của bạn (lương, làm thêm giờ, thưởng dự án dự kiến, KPI): <a href='/ChiPhiDuAn/KeHoachCaNhan'>Kế hoạch cá nhân ›</a></div></div>");
        }
        var NHOM_TEP = [["", "far fa-folder-open", "Tất cả"], ["HDLD", "far fa-file-signature", "Hợp đồng"], ["PLHD", "far fa-copy", "Phụ lục"], ["QDNS", "far fa-stamp", "Quyết định"], ["KTKL", "far fa-award", "Khen thưởng – kỷ luật"], ["KHAC", "far fa-folder", "Giấy tờ khác (GUQ…)"]];
        function veTabTep() {
            var ds = json((st.luong || {}).Tep), dem = {};
            ds.forEach(function (r) { dem[r.NhomMa || "KHAC"] = (dem[r.NhomMa || "KHAC"] || 0) + 1; });
            var loc_ = ds.filter(function (r) { return !st.tepNhom || (r.NhomMa || "KHAC") === st.tepNhom; });
            var chip = "<div class='hscn-tepchip' role='tablist'>" + NHOM_TEP.map(function (n) {
                var c = n[0] ? dem[n[0]] || 0 : ds.length;
                return "<button type='button' data-tepnhom='" + n[0] + "' class='" + (st.tepNhom === n[0] ? "chon" : "") + "' aria-selected='" + (st.tepNhom === n[0]) + "'><i class='" + n[1] + "' aria-hidden='true'></i>" + n[2] + "<span class='dem'>" + c + "</span></button>";
            }).join("") + "</div>";
            var than = !loc_.length ? "<div class='hscn-rong nho'>" + (ds.length ? "Không có tệp trong nhóm này." : "Chưa có tệp đính kèm trong hồ sơ (hợp đồng, phụ lục, quyết định bổ nhiệm / điều chuyển, khen thưởng – kỷ luật, giấy uỷ quyền…).") + "</div>" :
                "<div class='hscn-cuon'><table class='hscn-bang'><thead><tr><th>Tên tệp</th><th>Nhóm hồ sơ</th><th>Thuộc</th><th>Ngày tải lên</th><th class='so'>Dung lượng</th>" + (NS ? "<th class='giua'>Mở</th>" : "") + "</tr></thead><tbody>" +
                loc_.map(function (r) {
                    var kb = Number(r.DoLon || 0) / 1024, ten = (r.Ten || "") + (r.Loai && !String(r.Ten || "").toLowerCase().endsWith(String(r.Loai).toLowerCase()) ? r.Loai : "");
                    var mo = !NS ? "" : r.NhomMa === "HDLD" || r.NhomMa === "PLHD" || r.NhomMa === "KTKL" ? nutTep(r.RefType, r.RefId, r.ThuocVe, 0) :
                        "<a class='hscn-nutxem hscn-nutlink' href='" + (r.NhomMa === "QDNS" ? "/ThongTinNhanSu/QuyetDinhNhanSu" : "/HoSoDuAn/HoSoChung") + "' target='_blank' rel='noopener' title='Mở màn gốc' aria-label='Mở màn gốc'><i class='far fa-external-link' aria-hidden='true'></i></a>";
                    return "<tr><td><i class='far fa-file mr-1' aria-hidden='true'></i>" + esc(ten) + "</td><td>" + esc(r.Nhom || "") + "</td><td>" + esc(r.ThuocVe || "") + "</td><td>" + esc(ngayVi(r.Ngay)) + "</td>" +
                        "<td class='so'>" + (kb ? (kb > 1024 ? (kb / 1024).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " MB" : Math.round(kb) + " KB") : "—") + "</td>" + (NS ? "<td class='giua'>" + mo + "</td>" : "") + "</tr>";
                }).join("") + "</tbody></table></div>";
            return khoi("tep", "far fa-paperclip", "Hồ sơ đính kèm", chip + than, false) +
                "<div class='hscn-ghichu'><i class='far fa-info-circle' aria-hidden='true'></i><div>Gom tệp từ hợp đồng lao động, phụ lục, quyết định bổ nhiệm / điều chuyển / nghỉ việc, khen thưởng – kỷ luật và giấy tờ gắn hồ sơ ở Hồ sơ chung (giấy uỷ quyền…). " +
                (NS ? "Bấm 📎 để xem / tải / thêm tệp ở đúng chứng từ gốc." : "Cần bản sao, liên hệ phòng Nhân sự.") + "</div></div>";
        }
        function veTab() {
            var t = st.tab, h = t === "quatrinh" ? veTabQuaTrinh() : t === "hopdong" ? veTabHopDong() : t === "thue" ? veTabThue() : t === "tep" ? veTabTep() :
                t === "hs" ? "<div data-hscn-hs></div>" :   // 15/12/2026: hiệu suất theo thời gian (sb-hieusuat.js, quyền cắt ở máy chủ)
                t === "vd" ? "<div data-hscn-vd></div>" :   // 15/12/2026: bài vinh danh của người này (sb-vinhdanh.js — cảm xúc, chúc mừng ngay tại đây)
                t === "ls" ? khoi("ls", "far fa-history", "Lịch sử cập nhật hồ sơ của tôi", "<div data-hscn-ls><div class='hscn-rong nho'>Đang tải…</div></div>", false) : veTabChung();
            var $t = $k.find("[data-hscn-tab]").html(h);
            if (t === "ls") lichSu($t.find("[data-hscn-ls]"));
            if (t === "hs") { var eh = $t.find("[data-hscn-hs]")[0], veHs = function () { if (eh && eh.isConnected) window.SBHieuSuat.mount(eh, NS ? { nhanSuId: NS } : {}); };
                if (window.SBHieuSuat) veHs(); else $.ajax({ url: "/js/sb-hieusuat.js?v=1515hs5", dataType: "script", cache: true, global: false }).done(veHs); }
            if (t === "vd") { var el = $t.find("[data-hscn-vd]")[0], chay = function () { if (window.SBVinhDanh) window.SBVinhDanh.nguoi(el, NS ? { nhanSuId: NS } : { cuaToi: true }); };
                if (!document.querySelector("link[href*='sb-vinhdanh.css']")) { var l = document.createElement("link"); l.rel = "stylesheet"; l.href = "/css/sb-vinhdanh.css?v=1515khen"; document.head.appendChild(l); }
                if (window.SBVinhDanh) chay(); else $.ajax({ url: "/js/sb-vinhdanh.js?v=1515khen", dataType: "script", cache: true, global: false }).done(chay); }
            loc();
        }
        function ve() {
            var h = st.d.HoSo || {};
            var html = veDau() +
                "<div class='hscn-tabs' role='tablist'>" + TAB.map(function (t) { return "<button type='button' role='tab' data-tab='" + t[0] + "' aria-selected='" + (st.tab === t[0]) + "' class='" + (st.tab === t[0] ? "chon" : "") + "'><i class='" + t[1] + "' aria-hidden='true'></i>" + t[2] + "</button>"; }).join("") + "</div>" +
                (st.sua ? "<div class='hscn-loc'><input type='search' class='hscn-tim' data-sb-tim-rieng placeholder='Tìm thông tin (vd: ngân hàng, địa chỉ)…' aria-label='Tìm thông tin' value='" + esc(st.tim) + "'>" +
                    "<div class='hscn-chip'><button type='button' data-chip='' class='" + (st.chua ? "" : "chon") + "'>Tất cả</button><button type='button' data-chip='chua' class='" + (st.chua ? "chon" : "") + "'>Chưa có</button></div></div>" +
                    "<div class='hscn-chuthich'><span><i class='far fa-pen'></i>bấm dòng để sửa · Enter lưu · Esc huỷ</span><span class='bao'><i class='far fa-bell'></i>lưu ngay, báo phòng Nhân sự</span>" +
                    "<span class='duyet'><i class='far fa-hourglass-half'></i>phòng Nhân sự duyệt</span><span><i class='far fa-lock'></i>phòng Nhân sự cập nhật</span></div>" : "") +
                "<div class='hscn-tabnoi' data-hscn-tab></div>";
            var cuon = $k.scrollTop();
            $k.toggleClass("giau", giauSo()).toggleClass("dangsua", !!st.sua).html(html);
            veTab();
            if (st.luong === undefined) {   // 11/12/2026: nạp riêng, không chặn hồ sơ; lỗi / không có quyền thì ẩn khối
                st.luong = null;
                nguon.luong().then(function (d) { st.luong = d || {}; }, function () { st.luong = { loi: 1 }; }).always(function () { if ($.contains(document, $k[0])) ve(); });
            }
            vuaCuon(); $k.scrollTop(cuon);
            if (window.SBChamNhanh && SBChamNhanh.qrQuet) SBChamNhanh.qrQuet();
        }
        /* 07/12: theme.css ép .k-window-content{overflow:hidden!important} (popup khác cuộn trong .modal-body) →
           khi nằm thẳng trong popup Kendo, khung tự cuộn, cao vừa khít phần thân popup; tính lại khi popup đổi cỡ / phóng to */
        function vuaCuon() {
            var p = $k.parent(".k-window-content")[0]; if (!p) return;
            $k.css({ maxHeight: "", overflowY: "auto", overscrollBehavior: "contain" });
            var cs = getComputedStyle(p), dem = parseFloat(cs.paddingTop || 0) + parseFloat(cs.paddingBottom || 0);
            var cua = $k.closest(".k-window")[0], dau = cua ? cua.offsetHeight - p.offsetHeight : 50, toan = cua && $(cua).hasClass("sb-modal-mobile");
            // phần thân popup, nhưng không quá màn hình (máy tính: chừa 40px trên/dưới); offsetHeight không bị hiệu ứng phóng to khi mở ảnh hưởng
            var h = Math.min(p.clientHeight - dem, window.innerHeight - (toan ? 0 : 40) - dau - dem);
            if (h > 200) $k.css("maxHeight", h + "px");
            var w = $(p).data("kendoWindow"); if (w && !toan && cua.offsetTop + cua.offsetHeight > window.innerHeight) w.center();
        }

        function dong(t) {
            var sua = t.CaNhanSua > 0, gt = hien(t, t.GiaTri, t.GiaTriText);
            var ky = t.CaNhanSua == 2 ? "<i class='far fa-hourglass-half hscn-ky duyet' title='Phòng Nhân sự duyệt rồi mới đổi' aria-label='cần duyệt'></i>" : t.CaNhanSua == 3 ? "<i class='far fa-bell hscn-ky bao' title='Lưu ngay, phòng Nhân sự được báo để đối chiếu' aria-label='báo phòng Nhân sự'></i>" : "";
            var s = "<div class='hscn-dong" + (sua ? " sua" : " khoa") + "' data-cot='" + esc(t.Cot) + "' data-co='" + (gt ? 1 : 0) + "' data-tim='" + esc(boDau(t.Nhan + " " + gt)) + "'" + (sua ? " tabindex='0' aria-label='Sửa " + esc(t.Nhan) + "'" : "") + ">" +
                "<div class='hscn-nhan'>" + esc(t.Nhan) + ky + "</div>" +
                "<div class='hscn-gt'>" + (gt ? esc(gt) : sua ? "<span class='them'><i class='far fa-plus mr-1' aria-hidden='true'></i>Thêm</span>" : "<span class='trong'>—</span>") + "</div>" +
                "<div class='hscn-icon" + (sua ? "" : " khoa") + "' title='" + (sua ? "Sửa" : "Phòng Nhân sự cập nhật") + "'><i class='far " + (sua ? "fa-pen" : "fa-lock") + "' aria-hidden='true'></i></div>";
            if (t.DeXuatId) s += "<div class='hscn-cho'><i class='far fa-hourglass-half mr-1' aria-hidden='true'></i>Chờ duyệt: <b>" + esc(hien(t, t.DeXuatGiaTri, t.DeXuatText) || "(để trống)") + "</b> · gửi " + esc(gio(t.DeXuatNgay)) + "<a data-huy='" + t.DeXuatId + "'>Huỷ đề xuất</a></div>";
            return s + "</div>";
        }

        function loc() {
            var q = boDau(st.tim).trim(), loc_ = q || st.chua;
            $k.find(".hscn-dong").each(function () { var ok = (!q || this.getAttribute("data-tim").indexOf(q) >= 0) && (!st.chua || this.classList.contains("sua") && this.getAttribute("data-co") === "0"); this.style.display = ok ? "" : "none"; });
            $k.find(".hscn-khoi[data-khoi]").each(function () {   // 11/12 khối Thông tin chung: lọc thì ẩn khối không còn dòng
                if (!loc_) { this.style.display = ""; return; }
                this.style.display = $(this).find(".hscn-dong").filter(function () { return this.style.display !== "none"; }).length ? "" : "none";
            });
            $k.find(".hscn-nhom").each(function () {
                var co = $(this).find(".hscn-dong").filter(function () { return this.style.display !== "none"; }).length;
                this.style.display = co ? "" : "none";
                if (loc_ && co) this.classList.remove("dong"); else if (!loc_) this.classList.toggle("dong", st.dong[this.getAttribute("data-nhom")] != null ? st.dong[this.getAttribute("data-nhom")] : true);
            });
        }

        function moSua($d) {
            var t = (st.d.Truong || []).filter(function (x) { return x.Cot === $d.data("cot"); })[0];
            if (!t || t.CaNhanSua <= 0 || $d.find(".hscn-sua").length) return;
            $k.find(".hscn-sua").remove();
            var v = t.DeXuatId ? t.DeXuatGiaTri : t.GiaTri, o;
            if (t.Kieu === "chon") {
                o = "<select class='o'><option value=''>— chọn —</option>" + (st.dm[t.Nguon] || []).map(function (x) { return "<option value='" + esc(x.Value) + "'" + (String(x.Value).toUpperCase() === String(v || "").toUpperCase() ? " selected" : "") + ">" + esc(x.Text) + "</option>"; }).join("") + "</select>";
            } else if (t.Kieu === "bit") {
                o = "<select class='o'><option value=''>—</option><option value='1'" + (v === "1" || v === "True" ? " selected" : "") + ">Có</option><option value='0'" + (v === "0" || v === "False" ? " selected" : "") + ">Không</option></select>";
            } else if (t.Kieu === "date") o = "<input type='date' class='o' value='" + esc((v || "").slice(0, 10)) + "'>";
            else if (t.Kieu === "dai") o = "<textarea class='o' rows='2'>" + esc(v || "") + "</textarea>";
            else o = "<input type='" + (t.Kieu === "so" ? "number' step='any" : t.Cot === "Email" ? "email" : t.Cot === "SoDienThoai" ? "tel" : "text") + "' class='o' value='" + esc(v || "") + "'" + (t.Cot === "SoDienThoai" || t.Cot === "CCCD" || t.Cot === "SoTaiKhoan" ? " inputmode='numeric'" : "") + ">";
            var $s = $("<div class='hscn-sua'>" + o + "<button type='button' class='btn btn-primary' data-luu><i class='fas fa-check mr-1' aria-hidden='true'></i>" + (t.CaNhanSua == 2 ? "Gửi duyệt" : "Lưu") + "</button>" +
                "<button type='button' class='btn btn-light' data-huysua>Huỷ</button>" +
                (t.CaNhanSua == 2 ? "<div class='ghichu'>Thông tin này phòng Nhân sự duyệt rồi mới thay đổi (giữ đúng chứng từ lương, thuế, bảo hiểm).</div>" : t.CaNhanSua == 3 ? "<div class='ghichu'>Lưu ngay; phòng Nhân sự nhận thông báo để đối chiếu (dùng cho chuyển khoản lương, thuế, bảo hiểm).</div>" : "") + "</div>").appendTo($d);
            var $o = $s.find(".o").trigger("focus");
            $s.on("click", function (e) { e.stopPropagation(); });
            $s.find("[data-huysua]").on("click", function () { $s.remove(); });
            $s.find("[data-luu]").on("click", function () { luu(t, $o.val(), $s); });
            $o.on("keydown", function (e) {
                if (e.key === "Escape") { e.stopPropagation(); $s.remove(); $d.trigger("focus"); }
                if (e.key === "Enter" && !(t.Kieu === "dai" && e.shiftKey)) { e.preventDefault(); luu(t, $o.val(), $s); }
            });
        }

        function luu(t, v, $s) {
            var $b = $s.find("[data-luu]").prop("disabled", true);
            nguon.luu(t, v).then(function (r) {
                var kq = r && r.KetQua;
                bao(true, kq === "choduyet" ? "Đã gửi «" + t.Nhan + "» cho phòng Nhân sự duyệt." : kq === "daluu-baohr" ? "Đã lưu «" + t.Nhan + "» và báo phòng Nhân sự." : kq === "khongdoi" ? "Không có thay đổi." : kq === "huydexuat" ? "Đã huỷ đề xuất (giá trị trùng hiện tại)." : "Đã lưu «" + t.Nhan + "».");
                return tai();
            }, function (m) { $b.prop("disabled", false); bao(false, m); });
        }

        function lichSu($noi) {   // 11/12: vẽ trong tab «Lịch sử cập nhật» (trước là hộp nổi)
            function veLs() {
                nguon.lichsu().then(function (ds) {
                    if (!ds || !ds.length) { $noi.html("<div class='hscn-rong nho'>Chưa có thay đổi nào.</div>"); return; }
                    var tr = {}; (st.d.Truong || []).forEach(function (t) { tr[t.Cot] = t; });
                    $noi.html(ds.map(function (x) {
                        var t = tr[x.Cot] || { Kieu: x.Kieu }, cu = hien(t, x.GiaTriCu), moi = hien(t, x.GiaTriMoi);
                        var nhan = x.Loai === "dx" ? (x.TrangThai === 0 ? "<span class='hscn-the cho'>chờ duyệt</span>" : "<span class='hscn-the tc'>bị từ chối" + (x.LyDo ? ": " + esc(x.LyDo) : "") + "</span>") : (x.DaPhucHoi ? "<span class='hscn-the'>đã phục hồi</span>" : "");
                        return "<div class='hscn-ls'><div><b>" + esc(x.Nhan || x.Cot) + "</b> " + nhan + "<div><del>" + esc(cu || "(trống)") + "</del> → <b>" + esc(moi || "(trống)") + "</b></div>" +
                            "<div class='t'>" + esc(gio(x.Ngay)) + " · " + esc(x.Nguoi || "") + (x.GhiChu ? " · " + esc(x.GhiChu) : "") + "</div></div><div class='nut'>" +
                            (x.ChoPhucHoi ? "<button type='button' class='btn' data-ph='" + x.Id + "'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi</button>" : "") +
                            (x.Loai === "dx" && x.TrangThai === 0 ? "<button type='button' class='btn' data-hdx='" + x.Id + "'>Huỷ đề xuất</button>" : "") + "</div></div>";
                    }).join(""));
                }, function (m) { $noi.html("<div class='hscn-rong nho'>" + esc(m) + "</div>"); });
            }
            $noi.on("click", "[data-ph]", function () {
                if (!confirm("Phục hồi về giá trị trước lần sửa này?")) return;
                nguon.phuchoi(+this.getAttribute("data-ph")).then(function (r) { bao(true, r && r.SoBoQua ? "Không phục hồi: đã có thay đổi khác sau lần này." : "Đã phục hồi."); tai(); }, function (m) { bao(false, m); });
            });
            $noi.on("click", "[data-hdx]", function () { huyDx(+this.getAttribute("data-hdx")); });
            veLs();
        }

        function huyDx(id, sau) {
            if (!confirm("Huỷ đề xuất này?")) return;
            api("huy", { LsId: id }).then(function () { bao(true, "Đã huỷ đề xuất."); tai(); if (sau) sau(); }, function (m) { bao(false, m); });
        }

        $k.on("input", ".hscn-tim", function () { st.tim = this.value; loc(); });
        $k.on("click", "[data-chip]", function () { st.chua = this.getAttribute("data-chip") === "chua"; $k.find("[data-chip]").removeClass("chon"); $(this).addClass("chon"); loc(); });
        $k.on("click keydown", ".hscn-nhom>h6", function (e) {
            if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault();
            var $n = $(this).parent(), dong_ = !$n.hasClass("dong"); st.dong[$n.attr("data-nhom")] = dong_; $n.toggleClass("dong", dong_); this.setAttribute("aria-expanded", !dong_);
        });
        $k.on("click", ".hscn-dong.sua", function () { if ($(this).closest(".dangsua").length) moSua($(this)); });
        $k.on("keydown", ".hscn-dong.sua", function (e) { if ((e.key === "Enter" || e.key === " ") && e.target === this && $(this).closest(".dangsua").length) { e.preventDefault(); moSua($(this)); } });
        $k.on("click", "[data-huy]", function (e) { e.stopPropagation(); huyDx(+this.getAttribute("data-huy")); });
        $k.on("click", ".hscn-tabs [data-tab]", function () { st.tab = this.getAttribute("data-tab"); $k.find(".hscn-tabs [data-tab]").each(function () { var c = this.getAttribute("data-tab") === st.tab; this.classList.toggle("chon", c); this.setAttribute("aria-selected", c); }); veTab(); });
        $k.on("click", "[data-hscn='capnhat']", function () {   // «Cập nhật thông tin»: về tab chung, mọi khối ở chế độ sửa + ô tìm / «Chưa có»
            st.sua = !st.sua; st.tab = "chung"; st.suaKhoi = {}; if (!st.sua) { st.tim = ""; st.chua = false; }
            KHOI.forEach(function (k) { if (st.sua) st.suaKhoi[k.k] = 1; }); ve();
        });
        $k.on("click", "[data-suakhoi]", function () { var k = this.getAttribute("data-suakhoi"); st.suaKhoi[k] = !st.suaKhoi[k]; veTab(); });
        $k.on("click", "[data-qt]", function () {   // chi tiết một giai đoạn quá trình công tác & lương
            var r = json((st.luong || {}).QuaTrinh)[+this.getAttribute("data-qt")]; if (!r) return;
            var dd = function (n, v) { return "<div class='hscn-ls'><div><span class='t'>" + n + "</span><div>" + v + "</div></div></div>"; }, so = function (v) { return v != null ? "<span class='so-tien'>" + esc(tien(v)) + "</span>" : "—"; };
            var $h = hop("Giai đoạn " + ngayVi(r.TuNgay) + (r.DenNgay ? " – " + ngayVi(r.DenNgay) : " – nay"), dd("Phòng ban", esc(r.PhongBan || (st.d.HoSo || {}).PhongBan || "—")) + dd("Chức danh / vị trí", esc(r.ChucDanh || "—")) +
                dd("Bậc lương · hệ số", esc((r.Bac || "—") + (r.HeSo != null ? " · " + Number(r.HeSo).toLocaleString("vi-VN") : ""))) + dd("Mức lương cơ bản (quá trình thâm niên)", so(r.LuongCB)) +
                dd("Lương đóng bảo hiểm", so(r.LuongBH)) + dd("Căn cứ / quyết định", esc(r.CanCu || "—")));
            $h.toggleClass("hscn-giauhop", giauSo());
        });
        $k.on("click", "[data-hscn='xem']", function () { window.XemThongTinCaNhan(); });
        // 13/12/2026 dạng xem hồ sơ nhân sự (quyền Thông tin nhân sự): sửa đầy đủ / về dạng cũ / chips tệp / 📎 hộp tệp gốc
        $k.on("click", "[data-hscn='suaday']", function () { if (NS && window.showModal) window.showModal("/ThongTinNhanSu/ShowUpdatePopup?id=" + NS, "full"); });
        $k.on("click", "[data-hscn='dangcu']", function () { if (DOIDANG) DOIDANG("cu"); });
        $k.on("click", "[data-tepnhom]", function () { st.tepNhom = this.getAttribute("data-tepnhom") || ""; veTab(); });
        $k.on("click", "[data-dk]", function () {
            var loai = this.getAttribute("data-dk"), id = this.getAttribute("data-dkid"), ten = this.getAttribute("data-dkten");
            var duong = loai === "KTKL" ? "/KhenThuongKyLuat/KtklDinhKem/" : "/ThongTinNhanSu/HdldDinhKem/";
            var mo = function () { if (window.SBKT && SBKT.dinhKem) SBKT.dinhKem(loai, id, ten, null, duong); };
            if (window.SBKT && SBKT.dinhKem) mo(); else $.getScript("/js/sb-kt-congcu.js").done(mo);
        });
        $k.on("click", "[data-hscn='giau']", function () {   // 11/12/2026 che / hiện số tiền, nhớ trên máy này
            var g = !giauSo(); try { localStorage.setItem("sbHscnGiauSo", g ? "1" : "0"); } catch (e) { }
            ve();
        });
        $(window).on("resize.hscn", function () { if (!$.contains(document, $k[0])) return $(window).off("resize.hscn"); vuaCuon(); });
        var cuaSo = $k.closest(".k-window")[0];
        if (cuaSo && window.ResizeObserver) { var hen; var ro = new ResizeObserver(function () { if (!$.contains(document, $k[0])) return ro.disconnect(); clearTimeout(hen); hen = setTimeout(vuaCuon, 60); }); ro.observe(cuaSo); }
        tai();
    }

    /* ---------------- Phòng Nhân sự: duyệt đề xuất tự cập nhật ---------------- */
    function demDuyet() { return nsn("tusua-ds").then(function (ds) { return (ds || []).length; }); }
    function moDuyet(o) {
        o = o || {};
        var $h = hop("Đề xuất tự cập nhật hồ sơ chờ duyệt", "<div class='hscn-rong'>Đang tải…</div>");
        function hienGt(x, v, txt) { return hien({ Kieu: x.Kieu }, v, txt); }
        function ve() {
            nsn("tusua-ds").then(function (ds) {
                if (o.sau) o.sau((ds || []).length);
                if (!ds || !ds.length) { $h.find(".than").html("<div class='hscn-rong'>Không có đề xuất nào chờ duyệt.</div>"); return; }
                $h.find(".than").html(ds.map(function (x) {
                    return "<div class='hscn-ls'><div><b>" + esc(x.HoTen) + "</b> <span class='t'>" + esc([x.MaNhanSu, x.PhongBan].filter(Boolean).join(" · ")) + "</span>" +
                        "<div>" + esc(x.Nhan || x.Cot) + ": <del>" + esc(hienGt(x, x.GiaTriCu, x.TextCu) || "(trống)") + "</del> → <b>" + esc(hienGt(x, x.GiaTriMoi, x.TextMoi) || "(trống)") + "</b></div>" +
                        "<div class='t'>" + esc(x.NguoiGui) + " gửi " + esc(gio(x.NgayGui)) + (x.GhiChu ? " · " + esc(x.GhiChu) : "") + "</div></div>" +
                        (o.sua === false ? "" : "<div class='nut'><button type='button' class='btn' data-duyet='" + x.Id + "'><i class='fas fa-check mr-1' aria-hidden='true'></i>Duyệt</button>" +
                            "<button type='button' class='btn' data-tuchoi='" + x.Id + "'><i class='fas fa-times mr-1' aria-hidden='true'></i>Từ chối</button></div>") + "</div>";
                }).join(""));
            }, function (m) { $h.find(".than").html("<div class='hscn-rong'>" + esc(m) + "</div>"); });
        }
        $h.on("click", "[data-duyet]", function () {
            var $b = $(this).prop("disabled", true);
            nsn("tusua-duyet", { LsId: +this.getAttribute("data-duyet") }).then(function () { bao(true, "Đã duyệt và ghi vào hồ sơ (có nhật ký, phục hồi được ở Quản lý nhanh)."); ve(); }, function (m) { $b.prop("disabled", false); bao(false, m); });
        });
        $h.on("click", "[data-tuchoi]", function () {
            var ly = prompt("Lý do từ chối (người gửi sẽ thấy):"); if (ly == null) return;
            nsn("tusua-tuchoi", { LsId: +this.getAttribute("data-tuchoi"), GhiChu: ly }).then(function () { bao(true, "Đã từ chối."); ve(); }, function (m) { bao(false, m); });
        });
        ve();
    }

    window.SBHoSoCuaToi = { mount: mount, moDuyet: moDuyet, demDuyet: demDuyet };
})();

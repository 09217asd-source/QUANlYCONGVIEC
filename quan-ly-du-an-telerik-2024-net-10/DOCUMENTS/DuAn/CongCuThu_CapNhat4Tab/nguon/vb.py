S='/private/tmp/claude-501/s/574303446119/scratchpad/g/'; B='/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/FE/'
t=open(S+'ra2.js',encoding='utf-8').read()
def r(a,b,n=1):
    global t; c=t.count(a); assert c==n,(c,a[:120]); t=t.replace(a,b)
# Tab3: khoá theo phê duyệt + chống lưu đè + cho biết có dự toán nguồn lực
r('        function khoa() { return false; }\n','        // 16/12 thiết kế mới có phê duyệt: chờ duyệt / đã duyệt → khoá (popup dự án truyền ctx.khoaKh; nơi nhúng khác: máy chủ tự chặn)\n        function khoa() { return !!(ctx.khoaKh && ctx.khoaKh()); }\n')
r('            st.da = r.DuAn || {}; st.kh = r.KeHoach || null;','            st.phien = r.PhienLuu; st.coNl = !!r.CoNguonLuc;   // 16/12\n            st.da = r.DuAn || {}; st.kh = r.KeHoach || null;')
r('DanhSach: JSON.stringify({ Dong: ds }) })\n                .done(function (r) { bao("Đã lưu kế hoạch thực hiện.");','DanhSach: JSON.stringify({ PhienLuu: st.phien, Dong: ds }) })\n                .done(function (r) { bao("Đã lưu kế hoạch thực hiện.");')
# khoi
i=t.index('            da: function () {   // dự án chưa lưu: lấy tên + ngày ở tab 1')
t=t[:i]+'''            // 16/12: mọi ô «Dịch vụ / Hạng mục chính» (kể cả chưa tích) cho cột Phân loại tab 02; chọn phân loại chưa tích → tự tích ở tab 01
            dichVuTat: function () { var DOI = { PHANMEM: "PM", CHINHLY: "CL", PHANCUNG: "PC", SOHOA: "SH", TUVAN: "TV", TRIENKHAI: "TK" };
                return $root.find("#qaDichVu input").map(function () { var m = String(this.value || "").trim().toUpperCase(); return { Ma: DOI[m] || m, Ten: $.trim($(this).closest("label").text()) || m }; }).get(); },
            tichDv: function (ma) { var DOI = { PHANMEM: "PM", CHINHLY: "CL", PHANCUNG: "PC", SOHOA: "SH", TUVAN: "TV", TRIENKHAI: "TK" };
                var $i = $root.find("#qaDichVu input").filter(function () { var m = String(this.value || "").trim().toUpperCase(); return (DOI[m] || m) === ma; }); if ($i.length && !$i.prop("checked")) { $i.prop("checked", true).trigger("change"); dvDoi = true; } },
            soHd: function () { return $.trim($root.find("#HopDongSo").val() || ""); },
            khoaKh: function () { var d = t4 && t4.duyet(); return !!d && /^(CHODUYET|DADUYET)$/.test(d.TrangThai); },
            giaTriHd: function () { return soDau.gt || 0; }, dau: function (x) { soDau = x; veDau(); if (t1) { t1.veLd(); if (t2) t1.tamUng(t2.tamUng()); } }, chuyen: function (t) { chuyen(t); },
            duyetDoi: function () { veDau(); capNhatNut(); if (t3 && t3.veLai) t3.veLai(); },
            nlDaLuu: function () { $(document).trigger("sb:duAnDaLuu", [ctx.id()]); if (t3 && !t3.ban()) t3.nap(true); }, nlDoi: function () { veDau(); },
'''+t[i:]
a=t.index('        var daLuu = !!o.daLuu, tab = 1, t2 = null, t3 = null, tl = null;'); b=t.index('        /* 12/12 khuya — chủ dự án «toàn bộ dữ liệu và hiển thị đồng bộ với Kế hoạch chi phí»') if '        /* 12/12 khuya — chủ dự án «toàn bộ' in t else t.index('    /* 12/12 khuya — chủ dự án «toàn bộ dữ liệu và hiển thị đồng bộ')
t=t[:a]+r'''        var daLuu = !!o.daLuu, tab = 1, t1 = null, t2 = null, t3 = null, t4 = null, tl = null, soDau = {}, dvDoi = false, xemCv = false, cuoi = 4;
        /* 16/12/2026 thiết kế 4 tab cố định: 01 Thông tin chung · 02 Giá trị hợp đồng · 03 Tiến độ thanh toán · 04 Kế hoạch thực hiện.
           02 + 03 chung một bộ số liệu (Tab2); 04 = dự toán nguồn lực (SBDuAn4Tab.nguonLuc) + công việc & tiến độ (Tab3). Người không xem được hợp đồng: ẩn 02, 03. */
        setTimeout(function () { tl = TroLyAi(ctx, $root, function () {
            var x = tab === 1 ? troLy1(ctx, $root) : tab < 4 ? (t2 && t2.troLy()) : (t3 && t3.troLy());
            if (x) x.tab = tab; return x; }); tl.ve(); }, 0);
        var TEN = { 1: ["Thông tin chung", "far fa-info-circle"], 2: ["Giá trị hợp đồng", "far fa-file-invoice-dollar"], 3: ["Tiến độ thanh toán", "far fa-credit-card"], 4: ["Kế hoạch thực hiện", "far fa-calendar-alt"] };
        var $nav = $("<nav class='qa3-tabs' role='tablist' aria-label='Các bước dự án'>" + [1, 2, 3, 4].filter(function (k) { return ctx.xemHD || k === 1 || k === 4; }).map(function (k) {
                return "<button type='button' role='tab' data-t='" + k + "'><i class='" + TEN[k][1] + " q3-buoc-ic' aria-hidden='true'></i><span>0" + k + ". " + TEN[k][0] + "</span></button>"; }).join("") +
            "<button type='button' class='qa3-tl-nut' data-q3tl aria-expanded='false' title='Kiểm tra tự động + phân tích &amp; đề xuất bằng AI cho tab đang mở'><i class='fas fa-magic' aria-hidden='true'></i><span>Trợ lý AI</span><span class='q3-dem'></span></button></nav>");
        var $buoc = $body.find(".qa-buoc3"), $head = $root.find(".qa-head").first(); if ($buoc.length) $buoc.remove();
        $("<div class='q4-dinh'></div>").insertBefore($body).append($head, $nav);   // đầu popup + thanh tab luôn hiện khi cuộn
        var $p2 = $("<div class='qa-panel q3-panel' id='qa3Hd' role='tabpanel' hidden></div>"), $p3 = $("<div class='qa-panel q3-panel' id='qa3Tt' role='tabpanel' hidden></div>"), $p4 = $("<div class='qa-panel q3-panel' id='qa3Kh' role='tabpanel' hidden><div class='q4-kh-dau'></div><div class='q4-nl-khung'></div><div class='q4-cv-khung' hidden></div></div>");
        $body.find("#qaPanelGeneral").after($p2, $p3, $p4);
        $foot.find(".qa-tieptuc, #btnLuuNhap, #btnLuu").addClass("q3-t1");
        $("<button type='button' class='btn btn-light q3-tk' data-q3='quay'><i class='far fa-arrow-left'></i> Quay lại</button>").prependTo($foot);
        var $nhap = $("<button type='button' class='btn btn-light q3-tk' data-q3='nhap'></button>"), $tiep = $("<button type='button' class='btn btn-primary q3-tk' data-q3='tiep'></button>"), $them = $("<span class='q3-tk q4-duyet-nut'></span>");
        $foot.append($nhap, $them, $tiep);
        function gtri(id) { var $i = $root.find("#" + id), k = $i.data("kendoDatePicker") || $i.data("kendoDropDownList"), v = k && k.value ? k.value() : $i.val(); return v instanceof Date ? iso(v) : v; }
        function veDau() {   // dải thông tin đầu popup
            var $d = $root.find("#q4Dau"); if (!$d.length) return;
            var bd = gtri("ThoiGianBatDau"), kt = gtri("ThoiGianKetThuc"), n = soNgay(bd, kt), k = $root.find("#TrangThaiDuAnId").data("kendoDropDownList"), tt = k && k.value() ? $.trim(k.text()) : "", d = t4 && t4.duyet(), o1 = function (a, b, c) { return "<div" + (c ? " class='" + c + "'" : "") + "><span>" + a + "</span><b>" + b + "</b></div>"; };
            $root.find("#q4Ten").text(ctx.ten() || "Dự án mới").attr("title", ctx.ten()); $root.find("#q4Ma").text(ctx.ma());
            $d.html((ctx.xemHD ? o1("Giá trị hợp đồng", soDau.gt ? fs(soDau.gt, 0) : "–", "chinh") + o1("Trước VAT", soDau.truoc ? fs(soDau.truoc, 0) : "–") + o1("Tiền VAT", soDau.truoc ? fs(soDau.vat, 0) : "–") : "") +
                o1("Thời gian thực hiện", bd && kt ? ddmm(bd) + " – " + ddmm(kt) + (n ? " · " + n + " ngày" : "") : "–") + (tt ? o1("Trạng thái", E(tt)) : "") + (d && d.TrangThai !== "CHUACO" && w.SBDuAn4Tab ? o1("Kế hoạch", "<span class='q3-chip " + SBDuAn4Tab.TTD[d.TrangThai][1] + "'>" + SBDuAn4Tab.TTD[d.TrangThai][0] + "</span>") : ""));
        }
        $root.on("change", "#TenDuAn, #MaDuAn, #ThoiGianBatDau, #ThoiGianKetThuc, #TrangThaiDuAnId", function () { setTimeout(veDau, 0); });
        setTimeout(function () { ["ThoiGianBatDau", "ThoiGianKetThuc", "TrangThaiDuAnId"].forEach(function (id) { var k = $root.find("#" + id).data("kendoDatePicker") || $root.find("#" + id).data("kendoDropDownList"); if (k) { k.bind("change", veDau); k.bind("dataBound", veDau); } }); veDau(); }, 0);
        $head.on("click", "[data-q4]", function () {
            var v = this.getAttribute("data-q4"), ten = (ctx.ma() ? ctx.ma() + " — " : "") + ctx.ten();
            if (v === "nhantin") { if (w.sbSoTay) sbSoTay({ tab: "chat" }); }
            else if (v === "ghichu") { if (w.sbSoTay) sbSoTay({ tab: "gc", html: "<h1>" + E(ten) + "</h1><p><br></p>", tm: "Dự án" }); }
            else if (v === "tep") { chuyen(1); var $s = $root.find(".qa21-tep").first(); $s.closest("details").prop("open", true); if ($s.length) setTimeout(function () { $s[0].scrollIntoView({ block: "start" }); }, 50); }
        });
        function ban4() { return !!((t4 && t4.ban()) || (t3 && t3.ban())); }
        function ban1() { return !!((t1 && t1.ban()) || dvDoi); }
        function capNhatNut() {
            $nav.find("[data-t]").each(function () {
                var t = +this.getAttribute("data-t"); this.setAttribute("aria-selected", t === tab ? "true" : "false");
                this.disabled = t > 1 && !daLuu; this.title = this.disabled ? "Lưu thông tin chung trước để mở bước này" : "";
                $(this).toggleClass("q3-ban", t === 1 ? ban1() : t === 4 ? ban4() : !!(t2 && t2.ban()));
            });
            $foot.find(".q3-t1").toggle(tab === 1); $foot.find(".q3-tk").toggle(tab > 1);
            var d = t4 && t4.duyet(), tt = d ? d.TrangThai : "NHAP", them = "", sua_ = ctx.coKh;
            if (tab === cuoi && sua_ && d && d.DangDieuChinh && tt !== "CHODUYET") them += "<button type='button' class='btn btn-light' data-dl='HUYDC' title='Bỏ bản đang sửa, trở về bản đã duyệt'><i class='far fa-undo'></i> Bỏ điều chỉnh</button>";
            if (tab < cuoi) { $nhap.html("<i class='far fa-save'></i> Lưu").prop("hidden", false); $tiep.html("Lưu và tiếp tục <i class='fas fa-arrow-right'></i>").attr("data-l", "").prop("hidden", false); }
            else {
                $nhap.html("<i class='far fa-save'></i> Lưu nháp").prop("hidden", !sua_ || ctx.khoaKh());
                var chinh = null;
                if (tt === "CHODUYET") { if (d.DuyetDuoc) { chinh = ["DUYET", "fas fa-check", "Phê duyệt"]; them += "<button type='button' class='btn btn-light' data-dl='TRALAI'><i class='far fa-undo'></i> Yêu cầu điều chỉnh</button>"; } if (sua_) them += "<button type='button' class='btn btn-light' data-dl='RUT'>Rút lại</button>"; }
                else if (tt === "DADUYET") { if (sua_) chinh = ["DIEUCHINH", "far fa-pen", "Điều chỉnh kế hoạch"]; }
                else if (sua_) chinh = ["TRINH", "far fa-paper-plane", "Trình duyệt"];
                $tiep.prop("hidden", !chinh).attr("data-l", chinh ? chinh[0] : ""); if (chinh) $tiep.html("<i class='" + chinh[1] + "'></i> " + chinh[2]);
            }
            $them.html(them).toggle(tab === cuoi && !!them);
            $nhap.toggle(tab > 1 && !$nhap.prop("hidden")); $tiep.toggle(tab > 1 && !$tiep.prop("hidden"));
        }
        function veKhDau() {   // đầu tab 04: giá trị, khối lượng hạng mục, thời gian, chuyển giữa dự toán ↔ công việc
            var hm = t2 && t2.hangMuc ? t2.hangMuc() : [], bd = gtri("ThoiGianBatDau"), kt = gtri("ThoiGianKetThuc"), n = soNgay(bd, kt);
            $p4.find(".q4-kh-dau").html("<div class='q4-con' role='tablist'><button type='button' role='tab' data-xem='nl' aria-selected='" + !xemCv + "'>Dự toán nguồn lực</button><button type='button' role='tab' data-xem='cv' aria-selected='" + xemCv + "'>Công việc &amp; tiến độ</button></div>" +
                "<div class='q4-kh-tt'>" + (ctx.xemHD && soDau.gt ? "<span>Giá trị HĐ <b>" + fs(soDau.gt, 0) + "</b></span>" : "") + hm.slice(0, 4).map(function (h) { return "<span title='" + E(h.NoiDung) + "'>" + E(/^Chưa/.test(h.PhanLoai) ? h.NoiDung : h.PhanLoai || h.NoiDung) + " <b>" + fs(h.SoLuong) + " " + E(h.DVT || "") + "</b></span>"; }).join("") + (hm.length > 4 ? "<span>+" + (hm.length - 4) + " hạng mục</span>" : "") +
                (bd && kt ? "<span>" + ddmm(bd) + " – " + ddmm(kt) + " <b>" + n + " ngày</b></span>" : "") + "</div><span class='q3-gian'></span><button type='button' class='btn btn-light q3-nut' data-kh-cn title='So khối lượng kế hoạch với bảng giá hiện tại'><i class='far fa-sync-alt'></i> Cập nhật kế hoạch</button>");
            $p4.find(".q4-nl-khung").prop("hidden", xemCv); $p4.find(".q4-cv-khung").prop("hidden", !xemCv);
        }
        function nap3() { t3 = t3 || Tab3(ctx, $p4.find(".q4-cv-khung")); return t3.nap().done(function () { t3.dongBoDv(); }); }
        $p4.on("click", "[data-xem]", function () { xemCv = this.getAttribute("data-xem") === "cv"; veKhDau(); if (xemCv) nap3(); else t4.ve(); capNhatNut(); })
            .on("click", "[data-kh-cn]", function () { xemCv = false; veKhDau(); t4.capNhatTuGia(t2 && t2.hangMuc ? t2.hangMuc() : null); });
        function nap2() { if (!ctx.xemHD) return; var moi = !t2; t2 = t2 || Tab2(ctx, $p2, $p3); t2.nap(); if (!moi) t2.veLai(); }
        function chuyen(t) {
            if ((t === 2 || t === 3) && !ctx.xemHD) t = 4; if (t > 1 && !daLuu) return;
            tab = t;
            $root.find("#qaPanelGeneral").toggleClass("qa21-mo", t === 1).prop("hidden", t !== 1);
            $p2.prop("hidden", t !== 2); $p3.prop("hidden", t !== 3); $p4.prop("hidden", t !== 4);
            if (t === 2 || t === 3) nap2();
            if (t === 4) { nap2(); t4 = t4 || w.SBDuAn4Tab.nguonLuc(ctx, $p4.find(".q4-nl-khung")); veKhDau(); t4.nap().done(function () { veKhDau(); capNhatNut(); }); if (xemCv) nap3(); }
            if (t === 1 && t1 && t2 && t2.tamUng) t1.tamUng(t2.tamUng());
            capNhatNut(); veDau(); if (tl) setTimeout(tl.ve, 0);
            var $c = $root.closest(".k-window-content"); if ($c.length) $c.scrollTop(0); $body.scrollTop(0);
        }
        $nav.on("click", "[data-t]", function () { chuyen(+this.getAttribute("data-t")); });
        function lenhDuyet(l) {
            if (l === "TRINH") return luuTab(4, true).then(function () {
                if (!t4.tong() && !t4.coDong()) { var d = t4.duyet(); if (!d || !(d.Tong > 0)) { bao("Nhập dự toán trước khi trình duyệt.", true); return $.Deferred().reject().promise(); } }
                return hoiCo("Trình duyệt kế hoạch?", "Tổng dự toán " + fs(t4.tong() || (t4.duyet() || {}).Tong, 0) + " đ. Kế hoạch sẽ khoá đến khi có kết quả duyệt; người duyệt nhận thông báo.", "Trình duyệt").then(function () { return t4.lenh("TRINH").done(function () { bao("Đã trình duyệt."); }); });
            });
            if (l === "DUYET") return hoiCo("Phê duyệt kế hoạch?", "Tổng dự toán " + fs((t4.duyet() || {}).Tong, 0) + " đ. Bản duyệt được lưu thành phiên bản, không sửa được.", "Phê duyệt").then(function () { return t4.lenh("DUYET").done(function () { bao("Đã phê duyệt."); t4.nap(true); if (t3) t3.nap(true); }); });
            if (l === "HUYDC") return hoiCo("Bỏ bản điều chỉnh?", "Dự toán và bảng công việc trở về đúng bản đã duyệt, tổng " + fs((t4.duyet() || {}).TongHieuLuc, 0) + " đ. Các lần lưu của bản điều chỉnh vẫn còn trong Lịch sử.", "Bỏ điều chỉnh").then(function () { return t4.lenh("HUYDC").done(function () { bao("Đã trở về bản đã duyệt."); t4.nap(true); if (t3) t3.nap(true); }); });
            if (l === "TRALAI") return hoiLyDo("Yêu cầu điều chỉnh", "Ghi rõ nội dung cần sửa, người lập kế hoạch sẽ nhận thông báo.", "Vd: Giảm đơn giá nhân công số hóa").then(function (v) { return t4.lenh("TRALAI", v); });
            if (l === "RUT") return t4.lenh("RUT").done(function () { bao("Đã rút lại, có thể sửa tiếp."); });
            if (l === "DIEUCHINH") return hoiLyDo("Điều chỉnh kế hoạch đã duyệt", "Bản đã duyệt vẫn có hiệu lực tới khi bản điều chỉnh được duyệt. Chi phí thực tế không thay đổi.", "Vd: Phụ lục 01 tăng khối lượng số hóa").then(function (v) { return t4.lenh("DIEUCHINH", v); });
        }
        $foot.on("click", "[data-q3='quay']", function () { chuyen(tab === 4 && !ctx.xemHD ? 1 : tab - 1); })
             .on("click", "[data-q3='nhap']", function () { luuTab(tab); })
             .on("click", "[data-dl]", function () { var $b = $(this).prop("disabled", true); lenhDuyet(this.getAttribute("data-dl")).always(function () { $b.prop("disabled", false); }); })
             .on("click", "[data-q3='tiep']", function () {
                 var $b = $(this).prop("disabled", true), l = this.getAttribute("data-l");
                 (l ? lenhDuyet(l) : luuTab(tab).done(function () { chuyen(tab + 1); })).always(function () { $b.prop("disabled", false); });
             });
        $foot.find("button[onclick*='closePopUp']").attr("onclick", null).off("click.q3").on("click.q3", function () {
            var con = [ban1() ? "Thông tin chung" : "", t2 && t2.ban() ? "Giá trị hợp đồng / Tiến độ thanh toán" : "", ban4() ? "Kế hoạch thực hiện" : ""].filter(Boolean);
            if (con.length) return hoiCo("Bỏ thay đổi chưa lưu?", "Chưa lưu: " + con.join(", ") + ".", "Bỏ và đóng").done(function () { if (typeof w.closePopUp === "function") closePopUp(); });
            if (typeof w.closePopUp === "function") closePopUp();
        });
        var cho = null;   // lời hứa chờ «Thông tin chung» lưu xong (khi lưu từ tab khác lúc dự án chưa có, hoặc vừa tự tích hạng mục)
        function luuTab1() {
            if (cho) return cho.promise();
            if ((typeof w.qaValidateRequired === "function" && !w.qaValidateRequired()) || (w.qaThemKiem && !w.qaThemKiem())) {
                chuyen(1); return $.Deferred().reject().promise();
            }
            cho = $.Deferred(); var p = cho.promise();
            w.qaNhapLuu = true;   // lưu tab 1 nhưng không chuyển tab / không đóng
            try { w.LuuThongTin(false); } catch (e) { cho.reject(); cho = null; }
            setTimeout(function () { w.qaNhapLuu = false; }, 4000);
            return p;
        }
        function luuTab(t, im) {
            var go = function () {
                if (t < 4) { if (!t2) return $.Deferred().resolve().promise(); return t2.luu().done(function () { if (dvDoi && w.qaThemLuu && ctx.coKh) { w.qaThemLuu(ctx.id()); dvDoi = false; capNhatNut(); } }); }
                if (ctx.khoaKh()) return $.Deferred().resolve().promise();
                var lam = t3 && t3.ban() ? t3.luu() : $.Deferred().resolve().promise();   // công việc trước (dòng dự toán gắn vào công việc), dự toán sau
                return lam.then(function (r) { if (t4.ban()) return t4.luu(); if (r) { veKhDau(); return t4.nap(true); } if (!im) bao("Không có thay đổi cần lưu."); });
            };
            if (daLuu && ctx.id()) return go();
            return luuTab1().then(go);
        }
        capNhatNut();
        if (w.sbQ3MoNl) { w.sbQ3MoNl = false; if (daLuu && o.duAnId) setTimeout(function () { chuyen(4); }, 0); }   // 16/12 link chuông điều chỉnh kế hoạch
        if (w.sbQ3MoKh) { if (daLuu && o.duAnId) setTimeout(function () { xemCv = true; chuyen(4); }, 0); else w.sbQ3MoKh = false; }   // 15/12 link chuông người phụ trách
        var th1 = ThoiHan1(ctx, $root);   // 14/12 hạn chót tự tính trong «Hợp đồng và mốc thời gian»
        if (w.SBDuAn4Tab) t1 = SBDuAn4Tab.tab1(ctx, $root);
        $root.on("change", "#qaDichVu input", function () { if (t2) setTimeout(function () { if (tab !== 1) t2.veLai(); }, 0); });
        if (daLuu && ctx.xemHD) setTimeout(function () { nap2(); }, 250);   // số liệu đầu popup + sẵn sàng tab 02 / 03
        if (daLuu && ctx.id() && w.SBDuAn4Tab) setTimeout(function () { if (!t4) { t4 = SBDuAn4Tab.nguonLuc(ctx, $p4.find(".q4-nl-khung")); t4.napDuyet(); } }, 400);
        var api = {
            chuyen: chuyen,
            // gọi sau khi «Thông tin chung» lưu thành công: tiepTuc → mở tab kế tiếp tại chỗ
            daLuu: function (id, tiepTuc) {
                daLuu = true; if (id) o.duAnId = id; dvDoi = false; capNhatNut(); veDau();
                if (th1) th1.luu(o.duAnId);   // 14/12 thời gian thực hiện hợp đồng (tab 01)
                if (t1) t1.luu(o.duAnId);      // 16/12 thông tin bổ sung
                if (cho) { var c = cho; cho = null; c.resolve(id); return; }   // đang lưu từ tab khác → giữ tab, lưu tiếp tab đó
                if (tiepTuc) chuyen(ctx.xemHD ? 2 : 4);
            },
            kiem: function () { return !t1 || t1.kiem(); },
            loiLuu: function () { if (cho) { var c = cho; cho = null; chuyen(1); c.reject(); } },
            ban: function () { return !!((t2 && t2.ban()) || ban4() || (t1 && t1.ban())); }
        };
        $root.data("q3", api);
        if (o.tab && daLuu) chuyen(o.tab);
        return api;
    }

'''+t[b:]
r('    w.SBDuAn3Tab = { khoi: khoi, moHop: moHop, keHoach: keHoach };','''    w.SBDuAn3Tab = { khoi: khoi, moHop: moHop, keHoach: keHoach,
        // tiện ích chung cho sb-duan-4tab.js
        _: { E: E, goi: goi, bao: bao, uid: uid, so: so, fs: fs, iso: iso, dn: dn, ddmm: ddmm, soNgay: soNgay, docExcel: docExcel, taiExcel: taiExcel, luoiExcel: luoiExcel, phimExcel: phimExcel, tuTinhKhiGo: tuTinhKhiGo, moHop: moHop, hoiCo: hoiCo, hoiLyDo: hoiLyDo, xemTruoc: xemTruoc, banhVe: banhVe } };''')
# Tab2 cho ngoài: hạng mục + tạm ứng; Tab3: vẽ lại
r('''        var me = { ban: function () { return st.ban; }, nap: nap, luu: luu, veLai: function () { if (st.daNap) ve(); },
''','''        var me = { ban: function () { return st.ban; }, nap: nap, luu: luu, veLai: function () { if (st.daNap) ve(); },
            hangMuc: function () { return st.hm.filter(function (h) { return !h.LaConLai && h.NoiDung; }).map(function (h) { return { Id: h.Id, NoiDung: h.NoiDung, DVT: h.DVT, SoLuong: so(h.SoLuong), MaDichVu: h.MaDichVu, PhanLoai: h.MaDichVu ? tenPl(h.MaDichVu) : "" }; }); },
            tamUng: function () { return st.daNap && st.hd.length ? st.hd.map(function (c) { return fs(so(dkHd(c).TyLeTamUng) || 0) + "%"; }).join(" · ") : "–"; },
''')
r('''        var me = { ban: function () { return st.ban; }, nap: nap, luu: luu, dongBoDv: dongBoDv,''','''        var me = { ban: function () { return st.ban; }, nap: nap, luu: luu, dongBoDv: dongBoDv, veLai: function () { if (st.daNap) ve(); },''')

# chi phí công việc khi đã có dự toán nguồn lực: chỉ đọc, KPI hiện tổng dự toán (gồm máy móc, chi phí khác chưa gắn công việc)
r('        function ve() { try { veThuc(); } finally { st.nho = null; } }','        function ve() { try { veThuc(); } finally { st.nho = null; } if (st.coNl) $p.find("[data-f=\'ChiPhiTr\']").prop("readonly", true).attr("title", "Tự cộng từ «Dự toán nguồn lực» (dòng gắn công việc này) — sửa ở đó"); }')
r('o("layer-group", "xanh", "Tổng chi phí kế hoạch", tr(t.cp) + " <small>trđ</small>")','o("layer-group", "xanh", "Tổng chi phí kế hoạch", tr(st.coNl && ctx.tongNl && ctx.tongNl() ? ctx.tongNl() : t.cp) + " <small>trđ" + (st.coNl && ctx.tongNl && ctx.tongNl() > t.cp ? " · gắn việc " + tr(t.cp) : "") + "</small>")')
r('<h6>Chi phí kế hoạch</h6>','<h6>Chi phí kế hoạch" + (st.coNl ? " <small>(gắn công việc)</small>" : "") + "</h6>')
r('            khoaKh: function () {','            daLuu: function () { return daLuu; },\n            tongNl: function () { return t4 ? t4.tong() : 0; },\n            khoaKh: function () {')
# ===== 16/12 chủ dự án «làm đúng theo mô tả, không thêm bớt, nếu dư thì xoá» =====
def rs(a,b,n=1): r(a,b,n)
# đầu popup: trạng thái dự án (không hiện trạng thái kế hoạch ở đây), bỏ Trợ lý AI
rs('''            "<button type='button' class='qa3-tl-nut' data-q3tl aria-expanded='false' title='Kiểm tra tự động + phân tích &amp; đề xuất bằng AI cho tab đang mở'><i class='fas fa-magic' aria-hidden='true'></i><span>Trợ lý AI</span><span class='q3-dem'></span></button></nav>");''','''            "</nav>");''')
i=t.index('        setTimeout(function () { tl = TroLyAi(ctx, $root, function () {'); j=t.index('if (x) x.tab = tab; return x; }); tl.ve(); }, 0);\n',i)+len('if (x) x.tab = tab; return x; }); tl.ve(); }, 0);\n'); t=t[:i]+t[j:]
rs('''(tt ? o1("Trạng thái", E(tt)) : "") + (d && d.TrangThai !== "CHUACO" && w.SBDuAn4Tab ? o1("Kế hoạch", "<span class='q3-chip " + SBDuAn4Tab.TTD[d.TrangThai][1] + "'>" + SBDuAn4Tab.TTD[d.TrangThai][0] + "</span>") : ""));''','''o1("Trạng thái", tt ? E(tt) : "–"));''')
rs('o1("Trước VAT", ','o1("Giá trị trước VAT", ')
# tab 04: một màn dự toán; bảng công việc chỉ mở khi vào từ chuông giao phụ trách, hoặc người không có quyền tài chính dự án
rs('''html("<div class='q4-con' role='tablist'><button type='button' role='tab' data-xem='nl' aria-selected='" + !xemCv + "'>Dự toán nguồn lực</button><button type='button' role='tab' data-xem='cv' aria-selected='" + xemCv + "'>Công việc &amp; tiến độ</button></div>" +''','''html(xemCv ? (ctx.coKh || ctx.xemHD ? "<button type='button' class='btn btn-light q3-nut' data-xem='nl'><i class='far fa-arrow-left'></i> Kế hoạch chi phí</button>" : "") :''')
rs('''<b>" + n + " ngày</b></span>" : "") + "</div><span class='q3-gian'></span><button type='button' class='btn btn-light q3-nut' data-kh-cn''','''<b>" + n + " ngày</b></span>" : "") + (dk4 && dk4.TrangThai !== "CHUACO" ? "<span class='q3-chip " + SBDuAn4Tab.TTD[dk4.TrangThai][1] + "'>" + SBDuAn4Tab.TTD[dk4.TrangThai][0] + "</span>" : "") + "</div><span class='q3-gian'></span><button type='button' class='btn btn-light q3-nut' data-kh-cn''')
rs("var hm = t2 && t2.hangMuc ? t2.hangMuc() : [], bd = gtri(","var dk4 = t4 && t4.duyet(), hm = t2 && t2.hangMuc ? t2.hangMuc() : [], bd = gtri(")
rs('''+ ddmm(bd) + " – " + ddmm(kt) + " <b>" + n''','''+ "Từ <b>" + ddmm(bd) + "</b> đến <b>" + ddmm(kt) + "</b> · <b>" + n''')
rs("duyetDoi: function () { veDau(); capNhatNut();","duyetDoi: function () { veDau(); capNhatNut(); if (tab === 4) veKhDau();")
rs("dvDoi = false, xemCv = false, cuoi = 4;","dvDoi = false, xemCv = !o.coKh && !o.xemHD, cuoi = 4;")
# tab 02
rs('''"<div class='q4-hd' data-hdi='" + ci + "'><i class='far fa-file-contract' aria-hidden='true'></i><input class='q3-o q4-hd-ten' data-hf='TenHopDong' value='" + E(c.TenHopDong) + "' placeholder='Tên hợp đồng' aria-label='Tên hợp đồng'>" +
                "<span class='q4-hd-so'>Số HĐ: <b>" + E(soHd(c) || "chưa có") + "</b></span>" +
                (c.moi ? "" : "<button type='button' class='btn btn-light q3-nut q2-chiico' data-k='tep-hd' data-hd='" + E(c.Id) + "' title='Tệp hợp đồng, phụ lục, bảng giá' aria-label='Tệp hợp đồng'><i class='far fa-paperclip'></i>" + (n ? " " + n : "") + "</button>") +
                "<span class='q3-gian'></span><label''','''"<div class='q4-hd' data-hdi='" + ci + "'>" + (st.hd.length > 1 ? "<b>" + E(c.TenHopDong || "Hợp đồng " + (ci + 1)) + "</b>" : "") +
                "<label''')
rs('''<button type='button' class='btn btn-light q3-nut' data-k='hd-phanbo' title='Chia giá trị hợp đồng xuống các dòng theo tỷ lệ đang có (đổi đơn giá)'>Chia xuống dòng</button>''','')
rs("<h5>Bảng giá hợp đồng</h5><span class='q3-gian'></span>\" +\n                \"<label class='q4-chon'><span>Trình bày</span><select class='q3-o' data-k='gomvat' aria-label='Trình bày có VAT hay chưa VAT'>","<h5>Bảng giá trị hợp đồng</h5><span class='q3-gian'></span>\" +\n                \"<label class='q4-chon'><span>Đơn giá</span><select class='q3-o' data-k='gomvat' aria-label='Đơn giá có VAT hay chưa VAT'>")
rs("data-k='excel-hm'><i class='far fa-file-excel'></i> Nhập Excel<","data-k='excel-hm'><i class='far fa-file-excel'></i> Nhập từ Excel<")
rs("data-k='mau-hm'><i class='far fa-download'></i> Tải mẫu<","data-k='mau-hm'><i class='far fa-download'></i> Tải Excel mẫu<")
rs('''menu([chuaDt.length ? ["lay-kh", "far fa-tasks", "Lấy " + chuaDt.length + " công việc từ kế hoạch"] : null, st.hm.length ? ["xuat-hm", "far fa-file-export", "Xuất Excel"] : null, ["ls",''','''menu([["ls",''')
rs("<th class='q4-c-nd'>Nội dung</th><th class='q2-dvt'>ĐVT</th><th class='q3-so q4-c-sl'>Số lượng</th>","<th class='q4-c-nd'>Nội dung công việc/Hạng mục</th><th class='q2-dvt'>ĐVT</th><th class='q3-so q4-c-sl'>SL</th>")
rs("\"<th class='q3-so q4-c-dg'>ĐG chưa VAT</th><th class='q3-so q4-c-tt'>Thành tiền trước VAT</th><th class='q4-c-vat'>VAT %</th>","\"<th class='q3-so q4-c-dg'>Đơn giá chưa VAT</th><th class='q3-so q4-c-tt'>Thành tiền trước VAT</th><th class='q4-c-vat'>VAT (%)</th>")
rs('''<h6>Tóm tắt giá trị</h6><dl><div><dt>Giá trị trước VAT</dt>''','''<h6>Tóm tắt giá trị hợp đồng</h6><dl><div><dt>Tổng giá trị trước VAT</dt>''')
rs('<dt>Cộng tiền VAT</dt>','<dt>Tổng tiền VAT</dt>'); rs('''"<div><dt>Tiền VAT" +''','''"<div><dt>Tổng tiền VAT" +''')
rs('<dt>Tổng giá trị có VAT</dt>','<dt>Tổng giá trị hợp đồng</dt>'); rs('<h6>Cơ cấu theo phân loại</h6>','<h6>Cơ cấu giá trị hợp đồng</h6>')
rs('luoiExcel($g); $g.find(".q3-cuon")','luoiExcel($g); $g.find("tr.q3-xl-cot").remove(); $g.find(".q3-cuon")')   # bỏ hàng chữ cái A B C
# tab 03
rs('''s("Giá trị hợp đồng", o.gt) + s("Tạm ứng", o.tu) + s("Nghiệm thu kế hoạch", o.nt) + s("Thu hồi tạm ứng", o.th) + s("Thu kế hoạch", o.thu,''','''s("Tổng giá trị hợp đồng", o.gt) + s("Tổng tiền tạm ứng", o.tu) + s("Tổng nghiệm thu kế hoạch", o.nt) + s("Tổng thu hồi tạm ứng", o.th) + s("Tổng kế hoạch thu tiền", o.thu,''')
rs('s("Đã thu", o.da,','s("Tổng đã thu", o.da,'); rs('s("Còn phải thu", o.con,','s("Còn phải thu theo hợp đồng", o.con,')
rs('''(coTU ? "" : "<button type='button' class='btn btn-light q3-nut' data-k='them-tu'><i''','''("<button type='button' class='btn btn-light q3-nut' data-k='them-tu'" + (coTU ? " disabled title='Hợp đồng đã có đợt tạm ứng, sửa tỷ lệ ở đợt đó'" : "") + "><i''')
i=t.index('menu([["dk-mo", "far fa-sliders-h", "Điều khoản chung"]'); j=t.index('+ "</div>";',i); t=t[:i]+'menu([["ls", "far fa-history", "Lịch sử & phục hồi"]]) '+t[j:]
i=t.index('''            if (st.dkMo || !dot.length) h += "<div class='q4-dk'>'''); j=t.index('            var luyKe = {};',i)
t=t[:i]+'''            if (!ds.length) h += "<p class='q3-rong'>Chưa có đợt — bấm «Thêm đợt tạm ứng» hoặc «Thêm đợt thanh toán».</p>";\n'''+t[j:]
rs('''<td>" + E(x.MaDichVu ? tenPl(x.MaDichVu) : "") + "</td><td>" + E(x.NoiDung) + "</td><td>" + E(x.DVT || "") + "</td>" +
                        (lTU''','''<td>" + E(x.MaDichVu ? tenPl(x.MaDichVu) : "") + "</td><td>" + E(x.NoiDung) + (dat == null ? "" : "<small class='" + (dat ? "q4-phu" : "q4-canh") + "'><i class='fas " + (dat ? "fa-check" : "fa-exclamation-triangle") + "'></i> Luỹ kế " + fs(lk) + "% khối lượng" + (dat ? "" : ", cần tối thiểu " + fs(tt) + "%") + "</small>") + "</td><td>" + E(x.DVT || "") + "</td>" +
                        (lTU''')
i=t.index('''                        "<td class='q3-so q4-tu'>" + fs(sl > 0 ? p * 100 : 0) + "%" + (dat == null'''); j=t.index('''                        "<td class='q3-so q4-tu'>" + fs(dgT, 0)''',i); t=t[:i]+t[j:]
rs('''"<td class='q3-so q4-tu'>" + fs(tien, 0) + "</td></tr>";
                }).join("");''','''"<td class='q3-so q4-tu'>" + fs(tien, 0) + "</td><td class='q3-tt'>" + (lTU || d.DaThu || laCuoi ? "" : "<button type='button' class='q3-ic' data-k='kl-bo' data-hm='" + E(x.Id) + "'" + (kl > 0 ? "" : " disabled") + " title='Bỏ hạng mục này khỏi đợt (chuyển khối lượng sang đợt cuối)' aria-label='Bỏ hạng mục khỏi đợt'><i class='far fa-trash-alt'></i></button>") + "</td></tr>";
                }).join("");''')
rs('''<b>" + (lTU ? "Tạm ứng" : "Đợt " + d.SoDot) + "</b>" + chipDot(d) + "</div>"''','''<input class='q3-o' data-f='TenDot' maxlength='200' aria-label='Tên đợt' title='Tên đợt' value='" + E(/^Tạm ứng hợp đồng$/.test(d.TenDot || "") ? "Tạm ứng" : d.TenDot || "Đợt " + d.SoDot) + "'" + ro + "><span class='q4-dot-loai'>" + (lTU ? "Tạm ứng" : "Thanh toán") + "</span>" + chipDot(d) + "</div>"''')
rs("title='Từng hạng mục phải đạt, không lấy bình quân'>Mỗi hạng mục ≥</span>","title='Từng hạng mục phải đạt, không lấy bình quân'>KL tối thiểu</span>")
rs('"<label><span>Nghiệm thu dự kiến</span>"','"<label><span>Ngày dự kiến nghiệm thu</span>"'); rs('"<label><span>Thanh toán dự kiến</span>"','"<label><span>Ngày dự kiến thanh toán</span>"')
rs('''"<label><span>Tỷ lệ</span><span class='q2-hauto''','''"<label><span>" + (lTU ? "Tỷ lệ tạm ứng" : "Tỷ lệ nghiệm thu") + "</span><span class='q2-hauto''')
rs('''                    "<div class='q4-dot-tien'><span>Thu đợt này</span>''','''                    (lTU || !(tu > 0) ? "" : "<label><span title='% trên tổng tiền tạm ứng'>Thu hồi tạm ứng</span><span class='q2-hauto q2-hauto-nho'><input class='q3-o q3-so' data-f='TyLeThuHoi' inputmode='decimal' value='" + fs((d._th || 0) / tu * 100) + "'" + (d.DaThu || laCuoi ? " disabled title='" + (d.DaThu ? "Đã thu" : "Đợt cuối thu hồi phần còn lại") + "'" : "") + "><i>%</i></span></label>") +
                    "<div class='q4-dot-tien'><span>Kế hoạch thu</span>''')
i=t.index('''(d.Id && !d.DaThanhToan ? "<a class='q3-ic' href='/QuanLyThu/LapPhieu?dot='''); j=t.index('(d.DaThu ? "" :',i); t=t[:i]+t[j:]
rs('''<th class='q4-c-nd'>Nội dung</th><th class='q2-dvt'>ĐVT</th><th class='q3-so q4-c-sl'>" + (lTU ? "KL quy đổi" : "Khối lượng") + "</th><th class='q3-so q4-c-vat'>% HĐ</th>" +''','''<th class='q4-c-nd'>Nội dung công việc</th><th class='q2-dvt'>ĐVT</th><th class='q3-so q4-c-sl'>" + (lTU ? "KL quy đổi" : "SL") + "</th>" +''')
rs('''"<th class='q3-so q4-c-dg'>ĐG chưa VAT</th><th class='q3-so q4-c-tt'>Trước VAT</th><th class='q3-so q4-c-vat'>VAT %</th>''','''"<th class='q3-so q4-c-dg'>Đơn giá chưa VAT</th><th class='q3-so q4-c-tt'>Thành tiền trước VAT</th><th class='q3-so q4-c-vat'>VAT (%)</th>''')
rs('''"<th class='q3-so q4-c-tt'>Thành tiền có VAT</th></tr></thead><tbody>" + dong''','''"<th class='q3-so q4-c-tt'>Thành tiền có VAT</th><th class='q3-tt'>Thao tác</th></tr></thead><tbody>" + dong''')
i=t.index('''<div class='q4-hoso'><span>Hồ sơ:</span>'''); j=t.index('''                        "<dl class='q4-tinh'>''',i)
t=t[:i]+'''" + (!d.DaThu && d.NgayDuKien && soNgay(iso(new Date()), d.NgayDuKien) <= 8 ? "<div class='q4-hoso'><i class='far fa-clock'></i><span>Đến hạn, kế toán kiểm tra: khối lượng hoàn thành, hồ sơ nghiệm thu, hồ sơ đề nghị thanh toán, hóa đơn GTGT, ngày dự kiến nhận tiền.</span></div>" : "") +\n'''+t[j:]
i=t.index('''(tu > 0 ? "<div><dt>Thu hồi tạm ứng" + (rieng'''); j=t.index('''                        (d._gl ? "<div><dt>Giữ lại bảo hành''',i)
t=t[:i]+'''(tu > 0 ? "<div><dt>Thu hồi tạm ứng</dt><dd>" + fs(d._th || 0, 0) + "</dd></div>" : "") +\n'''+t[j:]
rs('''<div class='q4-tong'><dt>Thu đợt này</dt>''','''<div class='q4-tong'><dt>Số tiền dự kiến thu</dt>''')
i=t.index('''h += "<h6 class='q4-tieude'>Tổng hợp dòng tiền</h6>'''); j=t.index('''            if (st.kieuTT) {''',i)
t=t[:i]+'''h += "<h6 class='q4-tieude'>Tổng hợp kế hoạch dòng tiền</h6><div class='q3-cuon'><table class='q3-bang q4-bang'><thead><tr><th class='q4-c-dot'>Đợt</th><th class='q3-so'>Giá trị nghiệm thu</th><th class='q3-so'>Thu hồi tạm ứng</th>" + (tt2.gl ? "<th class='q3-so'>Giữ lại bảo hành</th>" : "") + "<th class='q3-so'>Kế hoạch thu tiền</th></tr></thead><tbody>" +
                    ds.map(function (d) { return "<tr><td>" + E(d.SoDot ? d.TenDot || "Đợt " + d.SoDot : "Tạm ứng") + "</td><td class='q3-so'>" + fs(d.SoDot ? d._nt || 0 : 0, 0) + "</td><td class='q3-so'>" + fs(d.SoDot ? d._th || 0 : 0, 0) + "</td>" + (tt2.gl ? "<td class='q3-so'>" + fs(d._gl || 0, 0) + "</td>" : "") + "<td class='q3-so'><b>" + fs(d._thuc, 0) + "</b></td></tr>"; }).join("") +
                    "</tbody><tfoot><tr class='q2-tongbg'><td>Tổng cộng</td><td class='q3-so'>" + fs(tt2.nt, 0) + "</td><td class='q3-so'>" + fs(tt2.th, 0) + "</td>" + (tt2.gl ? "<td class='q3-so'>" + fs(tt2.gl, 0) + "</td>" : "") + "<td class='q3-so'><b>" + fs(tt2.thu, 0) + "</b></td></tr></tfoot></table></div>";
            }
'''+t[j:]
rs('''          .on("click", "[data-k='dk-mo']"''','''          .on("click", "[data-k='kl-bo']", function () { datKl(st.dot[+$(this).closest("[data-d]").data("d")], this.getAttribute("data-hm"), 0); sua(); ve(); })
          .on("click", "[data-k='dk-mo']"''')
rs('''                var cY = hdCua(d.HopDongId), tuY = Math.round(gtHd(cY) * (so(dkHd(cY).TyLeTamUng) || 0) / 100), khY = 0;''','''                var cY = hdCua(d.HopDongId), tuY = Math.round(gtHd(cY) * (so(dkHd(cY).TyLeTamUng) || 0) / 100), khY = 0;
                if (dkHd(cY).ThuHoiTU !== "RIENG") { dotHd(cY).forEach(function (y) { if (y.SoDot > 0) y.TyLeThuHoi = tuY > 0 ? (y._th || 0) / tuY * 100 : 0; }); dkHd(cY).ThuHoiTU = "RIENG"; }   // 16/12 nhập tỷ lệ thẳng ở từng đợt''')
rs('''MocDieuKien: d.MocDieuKien || md,''','''MocDieuKien: d.MocDieuKien || "",''')   # tên đợt có ô riêng, không chép sang điều kiện
rs("(lTU ? \"\" : \"<label><span title='Từng hạng mục","(lTU ? \"\" : \"<label class='q4-pt'><span title='Từng hạng mục")
rs("\"<label><span>\" + (lTU ? \"Tỷ lệ tạm ứng\"","\"<label class='q4-pt'><span>\" + (lTU ? \"Tỷ lệ tạm ứng\"")
rs("\"<label><span title='% trên tổng tiền tạm ứng'>","\"<label class='q4-pt'><span title='% trên tổng tiền tạm ứng'>")
rs("""    function goi(ten, data) {
""","""    function goi(ten, data, lan) {
""")
rs("""return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); },""","""
                // 16/12 CSDL báo khoá chéo (deadlock): giao dịch đã huỷ trọn vẹn → tự gửi lại tối đa 2 lần, không bắt người dùng bấm lại
                if (r && /deadlock/i.test(r.Message || "")) { if ((lan || 0) < 2) { var cho = $.Deferred(); setTimeout(function () { goi(ten, data, (lan || 0) + 1).then(cho.resolve, cho.reject); }, 400 + Math.random() * 500); return cho.promise(); } return $.Deferred().reject("Máy chủ đang bận, hãy bấm lại sau vài giây.").promise(); }
                if (r && /timeout/i.test(r.Message || "")) return $.Deferred().reject("Máy chủ phản hồi quá lâu nên chưa xong — dữ liệu trên màn vẫn giữ, hãy bấm lại.").promise();
                return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); },""")
# tab 01: thời hạn theo thiết kế — Ngày hiệu lực + Thời hạn + đơn vị tính → gợi ý Ngày kết thúc
i=t.index('''        var $f = $("<div class='qa-field qa-full qa-th1'>'''); j=t.index('        function moc() {',i)
t=t[:i]+'''        var $f = $("<div class='qa-field qa-th1'><div class='form-group'><label>Thời hạn thực hiện</label><input class='qa-input' data-t1='SoNgay' inputmode='numeric' placeholder='90' aria-label='Thời hạn thực hiện'></div></div>" +
            "<div class='qa-field'><div class='form-group'><label>Đơn vị tính thời hạn</label><select class='qa-input' data-t1='LoaiNgay'><option value='LICH'>Ngày</option><option value='LV'>Ngày làm việc</option></select></div></div>");
        var $kqo = $("<div class='qa-field qa-full'><small class='qa-th1-kq'></small></div>"), $kt = $root.find("#ThoiGianKetThuc");
        $hl.closest(".qa-field").after($f); $kt.closest(".qa-field").after($kqo);
'''+t[j:]
rs("        function moc() { var k = ngay($ky),","        function moc() { var h0 = ngay($hl); if (h0) return h0; var k = ngay($ky),")
i=t.index('''            var tu = tinh(), m = moc(), cur = ngay($han), $kq = $f.find(".qa-th1-kq");'''); j=t.index('        function veO() {',i)
t=t[:i]+'''            var tu = tinh(), m = moc(), cur = ngay($han), kt = ngay($kt), $kq = $kqo.find(".qa-th1-kq");
            if (tu && (dien || !cur || cur === st.hanTu)) { datNgay($han, tu); cur = tu; }   // hạn hợp đồng đang lưu (không còn ô riêng) vẫn cập nhật để nhắc hạn đúng
            if (tu && !kt) { datNgay($kt, tu); kt = tu; }
            st.hanTu = tu; $kqo.prop("hidden", !tu && !cur);
            $kq.html(tu ? "Theo thời hạn hợp đồng: kết thúc <b>" + ddmm(tu) + "</b> (" + st.SoNgay + (st.LoaiNgay === "LICH" ? " ngày" : " ngày làm việc, trừ thứ 7, chủ nhật, ngày lễ") + " tính từ " + ddmm(m) + ")" + (kt !== tu ? " <button type='button' class='qa-th1-lk'>Dùng ngày này</button>" : "")
                : cur ? "Hạn hợp đồng đang lưu: <b>" + ddmm(cur) + "</b>" : "");
        }
'''+t[j:]
rs('''            $f.find("[data-t1='NgayBaoLanh']").val(st.NgayBaoLanh || "");\n''','')
rs('''$f.find("[data-t1='LoaiNgay']").val(st.LoaiNgay); $f.find("[data-t1='MocTinh']").val(st.MocTinh);''','''$f.find("[data-t1='LoaiNgay']").val(st.LoaiNgay);''')
rs('''        }).on("click", ".qa-th1-lk", function () { capNhat(true); st.sua = true; });''','''        });
        $kqo.on("click", ".qa-th1-lk", function () { var tu = tinh(); if (tu) datNgay($kt, tu); capNhat(true); st.sua = true; });
        [$hl, $kt].forEach(function ($i) { $i.on("change.th1", function () { capNhat(false); }); var k2 = kp($i); if (k2) k2.bind("change", function () { capNhat(false); }); });''')
open(B+'wwwroot/js/sb-duan-3tab.js','w',encoding='utf-8').write(t)
import shutil; shutil.copy(S+'4tab.js',B+'wwwroot/js/sb-duan-4tab.js')

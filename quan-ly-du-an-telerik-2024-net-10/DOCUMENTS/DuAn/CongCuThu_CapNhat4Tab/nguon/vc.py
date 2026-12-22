S='/private/tmp/claude-501/s/574303446119/scratchpad/g/PopupAddNew.cshtml'; D='/Users/hidayapplestore/rose/quan-ly-du-an/PROJECTBASE/FE/Views/DuAn/QuanLyDuAn/PopupAddNew.cshtml'
t=open(S,encoding='utf-8',newline='').read(); crlf='\r\n' in t
t=t.replace('\r\n','\n')
def r(a,b,n=1):
    global t; c=t.count(a); assert c==n,(c,a[:110]); t=t.replace(a,b)
r('''                    <p class="qa-head__desc">Nhập đầy đủ''','''                    <span class="q4-ten"><span id="q4Ten"></span><span class="q4-ma" id="q4Ma"></span></span>@* 16/12 đầu popup mảnh: tên + mã, số liệu hợp đồng (sb-duan-3tab.js veDau) *@
                    <p class="qa-head__desc">Nhập đầy đủ''')
r('''            <div class="qa-timo" data-sb-timo-vao></div>
''','''            <div class="q4-dau" id="q4Dau"></div>
            <div class="qa-timo" data-sb-timo-vao></div>
''')
r('<h5>Hợp đồng và mốc thời gian</h5></div><div class="qa-fields">','<h5>Hợp đồng và mốc thời gian</h5></div><div class="qa-fields" id="qa4Hd">')
r('<link rel="stylesheet" href="~/css/sb-duan-3tab.css?v=1418v" />','<link rel="stylesheet" href="~/css/sb-duan-3tab.css?v=1612a" />\n<link rel="stylesheet" href="~/css/sb-duan-4tab.css?v=1612a" />')
# xếp lại tab 01
r('<div class="qa-field"><div class="form-group"><label for="HopDongSo">','<div class="qa-field" id="qa4Mau"><div class="form-group"><label for="KeHoachMauId">Kế hoạch mẫu</label>@(Html.Kendo().DropDownListFor(m => m.KeHoachMauId).DataTextField("Text").DataValueField("Value").OptionLabel("Không dùng mẫu").Filter(FilterType.Contains).DataSource(s => s.Custom().Transport(tr => tr.Read(rd => rd.Action("GetAllComboBox", "KEHOACHMAU")))).HtmlAttributes(new { style = "width:100%" }))</div></div>\n                        <div class="qa-field"><div class="form-group"><label for="HopDongSo">')
r('''            if ($tb.length) $tb.after($them); else $g.append($them);
            $g.append($("#qa21BoSung"));''','''            // 16/12/2026 «làm đúng theo mô tả, dư thì xoá»: tab 01 chỉ còn ô trong thiết kế. Ô cũ dời vào #qa4Cu (ẩn, vẫn trong form) để số đang lưu không mất khi Lưu
            var op = function (id) { return $ph.find("#" + id).closest(".qa-field"); };   // $ph chưa nằm trong trang → tìm trong chính nó
            var $cu = $('<div id="qa4Cu" class="qa21-bosung" style="display:none !important" aria-hidden="true"></div>').append(op("LoaiDuAn"), op("MucDoUuTien"), op("NhaThau"));
            var $nd = $sec1.find(".qa-fields").first(), $tc = $secPt.find(".qa-fields").first(), $kh = $sec2.find(".qa-fields").first(), $hd = $("#qa4Hd");
            $sec1.find("#qaSec1").text("Thông tin nhận diện dự án");
            $nd.append(o("MaDuAn"), o("TenDuAn"), $dv, $("#qa4Mau"), o("TrangThaiDuAnId").removeClass("qa21-ngang").addClass("qa-full"));
            nhan("TrangThaiDuAnId", "Trạng thái dự án"); nhan("KeHoachMauId", "Kế hoạch mẫu áp dụng"); $dv.find("label").first().contents().first().replaceWith("Loại dự án / Nhóm dịch vụ ");
            $secPt.find("h5").first().text("Thông tin tổ chức thực hiện");
            nhan("qaPhongBan", "Phòng ban chủ trì"); nhan("NguoiChuTriId", "Người chủ trì / Leader dự án"); nhan("qaNhanSuTG", "Nhân sự tham gia"); nhan("MoTaNgan", "Ghi chú");
            $tc.append(op("DiaDiemTrienKhai").attr("id", "qa4DiaDiem"), o("MoTaNgan")); nhan("DiaDiemTrienKhai", "Địa điểm thực hiện"); $("#MoTaNgan").attr("placeholder", "");
            $trai.append($secPt);
            $sec2.find("#qaSec2").text("Thông tin chủ đầu tư và hợp đồng");
            var $loaiHd = QA_SUA ? o("LoaiHopDongId") : $them.find("#LoaiHopDongId").closest(".qa-field"), $secHd = $hd.closest("section");
            nhan("HopDongSo", "Số hợp đồng"); nhan("KyNgay", "Ngày ký hợp đồng"); nhan("DieuKienTrienKhai_BatDau", "Ngày hiệu lực"); nhan("ThoiGianBatDau", "Ngày bắt đầu"); nhan("ThoiGianKetThuc", "Ngày kết thúc");
            $cu.append(o("DieuKienTrienKhai_KetThuc"), o("NgayBatDau"), o("NgayBanGiao"), $hd.find(".form-check").closest(".qa-field"));
            $hd.append(o("HopDongSo"), o("KyNgay"), $loaiHd, o("DieuKienTrienKhai_BatDau"), o("ThoiGianBatDau"), o("ThoiGianKetThuc")); $kh.after($hd); $secHd.remove();
            $cu.append($sec3, $("#qa21BoSung"), $tb); if (!QA_SUA) $cu.append($them);
            $ph.remove(); $g.find(".qa21").first().after($tep.addClass("q4-teptren")); $tep.find("h5").first().text("Hồ sơ đính kèm"); $g.append($cu);
            $(".qlda-add .qa-tieptuc, .qlda-add .qa-khac").remove(); $(".qlda-add .qa-timo").attr("style", "display:none !important"); $("#btnLuuNhap").html('<i class="far fa-save"></i> Lưu').attr("title", "");''')
r('if ($tep.length)','if ($tep.length)',0)
r('''        if (window.SBDuAn3Tab) khoi3(); else $.ajax({ url: "/js/sb-duan-3tab.js?v=1418v", dataType: "script", cache: true }).done(khoi3);''','''        var tai = function (u) { return $.ajax({ url: u + "?v=1612a", dataType: "script", cache: true }); };
        if (window.SBDuAn3Tab && window.SBDuAn4Tab) khoi3(); else tai("/js/sb-duan-3tab.js").done(function () { tai("/js/sb-duan-4tab.js").done(khoi3); });''')
r('tab: QA_SUA && !QA_DUOCSUA ? 2 : 0 });','tab: QA_SUA && !QA_DUOCSUA && "@(ViewBag.XemHopDong == true)" === "@bool.TrueString" ? 2 : 0 });')
r('''            if (QA_SUA) return true;   // dự án cũ''','''            if (window.qa3 && qa3.kiem && !qa3.kiem()) return false;   // 16/12 mã trùng
            if (QA_SUA) return true;   // dự án cũ''')
r("""ThoiGianKetThuc: 'Hạn hoàn thành', NguoiChuTriId: 'Người quản lý dự án', LoaiDuAnId: 'Phân loại dự án', TrangThaiDuAnId: 'Trạng thái khởi tạo',""","""ThoiGianKetThuc: 'Ngày kết thúc', NguoiChuTriId: 'Người chủ trì / Leader dự án', TinhThanhId: 'Tỉnh/Thành phố',""")
r('ở tab 2 / 3. Bỏ thay đổi','ở các tab. Bỏ thay đổi')
r("$days.text(n + ' ngày');","$days.text((n + 1) + ' ngày');   // 16/12 tính cả ngày đầu và ngày cuối, cùng cách đếm với đầu popup và tab 04")
r('thieu.push("Dịch vụ / Hạng mục chính")','thieu.push("Loại dự án / Nhóm dịch vụ")'); r('thieu.push("Phòng ban phụ trách")','thieu.push("Phòng ban chủ trì")')
r('''            o("TrangThaiDuAnId").addClass("qa21-ngang"); o("MoTaNgan")''','''            o("MoTaNgan")''')
if crlf: t=t.replace('\n','\r\n')
open(D,'w',encoding='utf-8',newline='').write(t)

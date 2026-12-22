# -*- coding: utf-8 -*-
"""
Sinh wwwroot/css/theme-bomau5.css — 5 bộ màu Multi-Theme (12/12/2026, yêu cầu chủ dự án):
emerald (mặc định cho người chưa chọn) · teal · indigo · ocean · dark-mint (tối)
+ 12/12 bổ sung 5 bộ theo hệ thiết kế hãng lớn: carbon-dark (tối) · sap-fiori · material (menu sáng) · odoo · tuong-phan-cao.
+ 12/12 chiều thêm 5 bộ phổ biến: ant · github-toi (tối) · nord · catppuccin (tối) · salesforce.
+ 12/12 chiều thêm 5 bộ dịu nhẹ: hong-phan · oai-huong · dao · bac-ha (menu sáng) · hong-kim.
+ 12/12 tối thêm 7 bộ ngày lễ Việt Nam (tự bật theo ngày): le-tet · le-codo · le-trungthu · le-phunu (menu sáng) · le-nhagiao · le-giangsinh (Noel) · le-namoi (Tết Dương lịch).

Hoà vào hệ theme sẵn có: mỗi theme khai báo BỘ BIẾN CHUẨN cũ (--primary-color, --bg-body, --bs-bg-menu-left…, cùng khuôn
theme-xanhla.css / khối chuẩn hoá cuối theme-*.css) từ bảng màu yêu cầu; biến tên mới (--primary, --bg-main, --bg-surface,
--bg-hover, --bg-sidebar, --text-sidebar…) là bí danh khai báo ở sb-theme-chuan.css mục 15 (dùng chung mọi theme, cũ lẫn mới).

AA: phần mềm dùng --primary-color làm CHỮ trên nền trắng và làm NỀN cho chữ trắng (nút). Màu chính yêu cầu dưới 4,5:1
(emerald #059669 3,77 · teal #0D9488 3,74) → --primary-color = sắc đậm hơn cùng màu đạt AA; màu gốc giữ ở --primary-brand
(gạch chân tab, viền, tiến độ, switch, biểu đồ, chấm chọn). dark-mint: chữ trên nút = #0F172A.

Chạy:  python3 theme_bomau5_12-12.py <đường dẫn wwwroot/css>     (ghi đè toàn tệp, chạy lại được)
"""
import sys, os, colorsys

def hx(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def th(c):
    return '#%02X%02X%02X' % tuple(max(0, min(255, round(v * 255))) for v in c)
def lum(h):
    def f(v): return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = hx(h); return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
def tp(a, b):
    la, lb = lum(a), lum(b); return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
def tron(a, b, t):   # t phần a + (1-t) phần b
    A, B = hx(a), hx(b); return th(tuple(A[i] * t + B[i] * (1 - t) for i in range(3)))
def dam(h, nen='#FFFFFF', muc=4.6):
    """làm đậm cùng sắc (giảm L) đến khi tương phản ≥ muc trên nen"""
    r, g, b = hx(h); hh, l, s = colorsys.rgb_to_hls(r, g, b)
    while tp(th(colorsys.hls_to_rgb(hh, l, s)), nen) < muc and l > 0.02: l -= 0.005
    return th(colorsys.hls_to_rgb(hh, l, s))
def sang(h, nen, muc=4.6):
    r, g, b = hx(h); hh, l, s = colorsys.rgb_to_hls(r, g, b)
    while tp(th(colorsys.hls_to_rgb(hh, l, s)), nen) < muc and l < 0.98: l += 0.005
    return th(colorsys.hls_to_rgb(hh, l, s))
def rgba(h, a):
    r, g, b = (round(v * 255) for v in hx(h)); return 'rgba(%d, %d, %d, %s)' % (r, g, b, a)

# ---- bảng màu yêu cầu (nguyên văn chủ dự án 12/12) + phần tự chọn: chữ phụ / chữ mờ / chữ mục menu đang chọn / dải biểu đồ ----
T = [
    dict(k='emerald', ten='Emerald', toi=False, p='#059669', ph='#047857', pc='#047857', pch='#065F46', ac='#D97706', bg='#F8FAFC', mat='#FFFFFF', vien='#E2E8F0',
         sb='#064E3B', sbc='#D1FAE5', chu='#1E293B', phu='#475569', mo='#64748B', sbd='#FFFFFF',
         chart=['#059669', '#D97706', '#0E7490', '#047857', '#84CC16', '#64748B', '#6EE7B7', '#B45309']),
    dict(k='teal', ten='Teal', toi=False, p='#0D9488', ph='#0F766E', pc='#0F766E', pch='#115E59', ac='#0284C7', bg='#F4F6F8', mat='#FFFFFF', vien='#DFE3E8',
         sb='#161C24', sbc='#919EAB', chu='#212B36', phu='#454F5B', mo='#5F6E7C', sbd='#FFFFFF',
         chart=['#0D9488', '#0284C7', '#7C3AED', '#115E59', '#F59E0B', '#637381', '#5EEAD4', '#BE185D']),
    dict(k='indigo', ten='Indigo', toi=False, p='#4F46E5', ph='#4338CA', ac='#7C3AED', bg='#F9F8F6', mat='#FFFFFF', vien='#E7E5E4',
         sb='#1E1B4B', sbc='#C7D2FE', chu='#292524', phu='#57534E', mo='#6F6964', sbd='#FFFFFF',
         chart=['#4F46E5', '#7C3AED', '#0891B2', '#3730A3', '#D97706', '#78716C', '#A5B4FC', '#BE185D']),
    dict(k='ocean', ten='Ocean', toi=False, p='#1D4ED8', ph='#1E40AF', ac='#EA580C', bg='#F3F4F6', mat='#FFFFFF', vien='#E5E7EB',
         sb='#0F172A', sbc='#94A3B8', chu='#111827', phu='#374151', mo='#5B6472', sbd='#FFFFFF',
         chart=['#1D4ED8', '#EA580C', '#0891B2', '#1E3A8A', '#16A34A', '#6B7280', '#93C5FD', '#9333EA']),
    dict(k='dark-mint', ten='Dark Mint', toi=True, p='#34D399', ph='#10B981', ac='#60A5FA', bg='#121519', mat='#1B2026', vien='#2D3540',
         sb='#0D1013', sbc='#94A3B8', chu='#E2E8F0', phu='#CBD5E1', mo='#94A3B8', sbd='#34D399',
         chart=['#34D399', '#60A5FA', '#FBBF24', '#A78BFA', '#F87171', '#94A3B8', '#2DD4BF', '#F472B6']),
    # ---- 12/12 bổ sung 5 bộ theo hệ thiết kế hãng lớn (chủ dự án «Làm 5 bộ đề xuất»): chỉ lấy bảng màu, không logo/hình thương hiệu ----
    # IBM Carbon g100 (tối): nền #161616 / lớp #262626 / viền #393939, chữ #F4F4F4 / #C6C6C6; màu tương tác trên nền tối = blue-40 #78A9FF (chữ trên nút #161616)
    dict(k='carbon-dark', ten='Carbon Dark (IBM)', toi=True, p='#78A9FF', ph='#A6C8FF', ac='#BE95FF', bg='#161616', mat='#262626', vien='#393939',
         sb='#0B0B0B', sbc='#C6C6C6', chu='#F4F4F4', phu='#C6C6C6', mo='#A8A8A8', sbd='#FFFFFF', on='#161616',
         chart=['#78A9FF', '#BE95FF', '#3DDBD9', '#FF7EB6', '#FA4D56', '#A8A8A8', '#08BDBA', '#F1C21B']),
    # SAP Fiori Horizon: nền #F5F6F7, chữ #1D2D3E, nhãn #556B82, màu chính #0070F2 (mang chữ #0064D9 AA), menu nền xanh than như thanh shell
    dict(k='sap-fiori', ten='Kiểu SAP Fiori', toi=False, p='#0070F2', ph='#0064D9', pc='#0064D9', pch='#0054B6', ac='#E76500', bg='#F5F6F7', mat='#FFFFFF', vien='#D9D9D9',
         sb='#1D2D3E', sbc='#C5D3E0', chu='#1D2D3E', phu='#556B82', mo='#5B738B', sbd='#FFFFFF',
         chart=['#0070F2', '#E76500', '#256F3A', '#7858FF', '#0F828F', '#5B738B', '#89D1FF', '#C0399F']),
    # Material 3 (Google Workspace): nền #F8FAFD, chữ #1F1F1F / #444746, màu chính #0B57D0; menu trái SÁNG như Gmail (không gắn data-sb-menu-toi)
    dict(k='material', ten='Material (Google)', toi=False, menuSang=True, p='#0B57D0', ph='#0842A0', ac='#146C2E', bg='#F8FAFD', mat='#FFFFFF', vien='#DADCE0',
         sb='#F8FAFD', sbc='#444746', chu='#1F1F1F', phu='#444746', mo='#5E6166', sbd='#041E49',
         chart=['#0B57D0', '#146C2E', '#B3261E', '#7D5260', '#E37400', '#5E6166', '#8AB4F8', '#00796B']),
    # Odoo: tím mận #714B67, nhấn xanh mòng két #017E84, chữ #374151; menu nền mận đậm
    dict(k='odoo', ten='Kiểu Odoo', toi=False, p='#714B67', ph='#5A3B52', ac='#017E84', bg='#F9FAFB', mat='#FFFFFF', vien='#D8DADD',
         sb='#2E1F2B', sbc='#E3D3DF', chu='#1F2937', phu='#374151', mo='#5F6673', sbd='#FFFFFF',
         chart=['#714B67', '#017E84', '#E46E78', '#21B799', '#F4A460', '#6B7280', '#B88CAF', '#5B899E']),
    # Tương phản cao (người lớn tuổi / mắt kém): chữ đen trên trắng, chữ phụ ≥ 7:1, viền đậm, menu đen chữ trắng, mục chọn vàng
    dict(k='tuong-phan-cao', ten='Tương phản cao', toi=False, hc=True, p='#0033A0', ph='#00227A', ac='#9B0000', bg='#FFFFFF', mat='#FFFFFF', vien='#595959',
         sb='#000000', sbc='#FFFFFF', chu='#000000', phu='#1A1A1A', mo='#3D3D3D', sbd='#FFE14D',
         chart=['#0033A0', '#B00020', '#006400', '#7A0099', '#8A4B00', '#000000', '#007A7A', '#C2185B']),
    # ---- 12/12 chiều bổ sung 5 bộ phổ biến trên thế giới (chủ dự án «Làm 5 bộ đề xuất» lần 2): chỉ bảng màu, tên «Kiểu …», không logo ----
    # Ant Design 5 (Alibaba): màu chính #1677FF (mang chữ #0958D9 AA), nền #F5F5F5, viền #D9D9D9, menu tối #001529 như Sider tối
    dict(k='ant', ten='Kiểu Ant Design', toi=False, p='#1677FF', ph='#0958D9', pc='#0958D9', pch='#003EB3', ac='#FA8C16', bg='#F5F5F5', mat='#FFFFFF', vien='#D9D9D9',
         sb='#001529', sbc='#A6ADB4', chu='#1F1F1F', phu='#4A4A4A', mo='#666666', sbd='#FFFFFF',
         chart=['#1677FF', '#52C41A', '#FAAD14', '#722ED1', '#13C2C2', '#8C8C8C', '#EB2F96', '#FA541C']),
    # GitHub Dark Dimmed (tối dịu): nền #22272E / lớp #2D333B / viền #444C56, chữ #ADBAC7; màu chính #6CB6FF (accent.emphasis sáng — #539BF5 chỉ 4,47:1 trên lớp #2D333B; chữ trên nút #1C2128)
    dict(k='github-toi', ten='Kiểu GitHub tối dịu', toi=True, p='#6CB6FF', ph='#96D0FF', ac='#C69026', bg='#22272E', mat='#2D333B', vien='#444C56',
         sb='#1C2128', sbc='#ADBAC7', chu='#CDD9E5', phu='#ADBAC7', mo='#9AA5B1', sbd='#FFFFFF', on='#1C2128',
         chart=['#539BF5', '#57AB5A', '#C69026', '#B083F0', '#E5534B', '#768390', '#39C5CF', '#E275AD']),
    # Nord (sáng «Snow Storm»): nền #ECEFF4, chữ Polar Night #2E3440, màu chính Frost #5E81AC (tự đậm cho AA), menu Polar Night, mục chọn Frost #88C0D0
    dict(k='nord', ten='Kiểu Nord', toi=False, p='#5E81AC', ph='#4C6A93', ac='#D08770', bg='#ECEFF4', mat='#FFFFFF', vien='#D8DEE9',
         sb='#2E3440', sbc='#D8DEE9', chu='#2E3440', phu='#3B4252', mo='#4C566A', sbd='#88C0D0',
         chart=['#5E81AC', '#D08770', '#A3BE8C', '#B48EAD', '#EBCB8B', '#4C566A', '#88C0D0', '#BF616A']),
    # Catppuccin Mocha (tối pastel): base #1E1E2E / surface0 #313244 / surface1 #45475A, chữ #CDD6F4; màu chính Mauve #CBA6F7
    dict(k='catppuccin', ten='Kiểu Catppuccin (tối)', toi=True, p='#CBA6F7', ph='#B4BEFE', ac='#FAB387', bg='#1E1E2E', mat='#313244', vien='#45475A',
         sb='#181825', sbc='#BAC2DE', chu='#CDD6F4', phu='#BAC2DE', mo='#A6ADC8', sbd='#CBA6F7', on='#1E1E2E',
         chart=['#CBA6F7', '#89B4FA', '#A6E3A1', '#FAB387', '#F38BA8', '#9399B2', '#94E2D5', '#F9E2AF']),
    # Salesforce Lightning (SLDS 2): màu chính #0176D3, nền #F3F3F3, viền #DDDBDA, chữ #181818; menu xanh than #032D60
    dict(k='salesforce', ten='Kiểu Salesforce', toi=False, p='#0176D3', ph='#014486', ac='#DD7A01', bg='#F3F3F3', mat='#FFFFFF', vien='#DDDBDA',
         sb='#032D60', sbc='#D8E6FE', chu='#181818', phu='#444444', mo='#5C5C5C', sbd='#FFFFFF',
         chart=['#0176D3', '#DD7A01', '#2E844A', '#9050E9', '#06A59A', '#706E6B', '#78B0FD', '#BA0517']),
    # ---- 12/12 chiều thêm 5 bộ «dịu nhẹ» (chủ dự án: bộ màu nhiều phụ nữ thích chọn): pastel, menu trái sáng nhuộm màu (trừ Hồng kim menu tối) ----
    dict(k='hong-phan', ten='Hồng phấn', toi=False, menuSang=True, p='#DB2777', ph='#BE185D', ac='#7C3AED', bg='#FFF7FA', mat='#FFFFFF', vien='#F5D0E0',
         sb='#FDF0F6', sbc='#5B2140', chu='#3B1F2B', phu='#644050', mo='#7E5A69', sbd='#9D174D',
         chart=['#DB2777', '#7C3AED', '#F59E0B', '#0EA5E9', '#10B981', '#8B7280', '#F9A8D4', '#BE185D']),
    dict(k='oai-huong', ten='Tím oải hương', toi=False, menuSang=True, p='#8B5CF6', ph='#7C3AED', ac='#DB2777', bg='#FAF7FF', mat='#FFFFFF', vien='#E6DDF7',
         sb='#F3EEFF', sbc='#41315F', chu='#2E2440', phu='#54476B', mo='#6B5F82', sbd='#5B21B6',
         chart=['#8B5CF6', '#EC4899', '#06B6D4', '#F59E0B', '#22C55E', '#7C7490', '#C4B5FD', '#6D28D9']),
    dict(k='dao', ten='Đào san hô', toi=False, menuSang=True, p='#E8604C', ph='#C2412D', pc='#C2412D', pch='#A3321F', ac='#0D9488', bg='#FFF8F5', mat='#FFFFFF', vien='#F6DAD1',
         sb='#FFEFE8', sbc='#5E2A1F', chu='#3A2420', phu='#644640', mo='#7E5F57', sbd='#A3321F',
         chart=['#E8604C', '#0D9488', '#F59E0B', '#8B5CF6', '#3B82F6', '#8A7470', '#FDBA74', '#BE123C']),
    dict(k='bac-ha', ten='Bạc hà pastel', toi=False, menuSang=True, p='#14B8A6', ph='#0F766E', pc='#0F766E', pch='#115E59', ac='#DB2777', bg='#F4FBF9', mat='#FFFFFF', vien='#CDEDE6',
         sb='#E8F6F2', sbc='#1F4D45', chu='#1E3A35', phu='#43605A', mo='#58736D', sbd='#0F766E',
         chart=['#14B8A6', '#F472B6', '#8B5CF6', '#F59E0B', '#3B82F6', '#6B7F7A', '#99F6E4', '#0F766E']),
    # Hồng kim (rose gold): nền kem hồng, màu chính hồng đất (tự đậm cho AA), menu nâu hồng đậm sang trọng
    dict(k='hong-kim', ten='Hồng kim', toi=False, p='#B76E79', ph='#9E5562', ac='#B8860B', bg='#FBF6F4', mat='#FFFFFF', vien='#EAD9D3',
         sb='#3A2A2E', sbc='#E8D3D6', chu='#2F2326', phu='#5A474C', mo='#745F64', sbd='#F6C9D0',
         chart=['#B76E79', '#B8860B', '#5B8A72', '#7E6BA8', '#C77D5A', '#8A7A7D', '#E8B4BC', '#8C3A4A']),
    # ===== 12/12 BỘ MÀU NGÀY LỄ VIỆT NAM (tự bật theo ngày — Common.ThemeNgayLe, âm lịch giờ VN) =====
    # Tết Nguyên Đán (23 tháng Chạp → mùng 10 Tết): đỏ son + vàng kim, menu đỏ thẫm
    dict(k='le-tet', ten='Tết Nguyên Đán', toi=False, p='#C8102E', ph='#A00D25', ac='#B8860B', bg='#FFF8F0', mat='#FFFFFF', vien='#F3D9C4',
         sb='#5E0B14', sbc='#F8DCC0', chu='#2B1A14', phu='#5A4036', mo='#74584D', sbd='#F6C445',
         chart=['#C8102E', '#D4A017', '#2E7D32', '#E65100', '#8E24AA', '#8A7A70', '#F48FB1', '#6D4C41']),
    # Cờ đỏ sao vàng: 30/4 – 1/5, Quốc khánh 2/9, Giỗ Tổ Hùng Vương (10/3 âm)
    dict(k='le-codo', ten='Cờ đỏ sao vàng', toi=False, p='#DA251D', ph='#B71C1C', ac='#B8860B', bg='#FFFBF5', mat='#FFFFFF', vien='#F1DCCF',
         sb='#7A0F0F', sbc='#FDE3C2', chu='#2A1A16', phu='#58413A', mo='#725A52', sbd='#FFDD00',
         chart=['#DA251D', '#D4A017', '#1565C0', '#2E7D32', '#EF6C00', '#7D7470', '#F28B82', '#5D4037']),
    # Trung thu (12 → 15/8 âm): cam đèn lồng trên menu xanh đêm trăng
    dict(k='le-trungthu', ten='Trung thu', toi=False, p='#E8730C', ph='#C25E08', ac='#3949AB', bg='#FFF9F2', mat='#FFFFFF', vien='#F2DFCB',
         sb='#1E2448', sbc='#D5D9F2', chu='#25211C', phu='#534A40', mo='#6D6358', sbd='#FFC46B',
         chart=['#E8730C', '#3949AB', '#F9A825', '#00897B', '#C2185B', '#7A7268', '#FFCC80', '#283593']),
    # Phụ nữ (8/3, 20/10): hồng hoa, menu sáng
    dict(k='le-phunu', ten='Ngày Phụ nữ', toi=False, menuSang=True, p='#D6336C', ph='#B8255A', ac='#7C3AED', bg='#FFF5F8', mat='#FFFFFF', vien='#F6D2DF',
         sb='#FDEEF3', sbc='#5A1E36', chu='#3A1E29', phu='#63414F', mo='#7D5A68', sbd='#A61E4D',
         chart=['#D6336C', '#7C3AED', '#F59E0B', '#0EA5E9', '#10B981', '#8A7380', '#F9A8D4', '#9D174D']),
    # Nhà giáo Việt Nam (20/11): xanh lam mực + vàng phấn
    dict(k='le-nhagiao', ten='Nhà giáo Việt Nam', toi=False, p='#1D4ED8', ph='#1E40AF', ac='#B45309', bg='#F7F9FF', mat='#FFFFFF', vien='#D9E1F2',
         sb='#0F2A5F', sbc='#D6E0F5', chu='#1E2433', phu='#46506A', mo='#5E6882', sbd='#FACC15',
         chart=['#1D4ED8', '#D97706', '#059669', '#DC2626', '#7C3AED', '#6B7280', '#93C5FD', '#1E3A8A']),
    # Giáng sinh – Noel (20 → 26/12): đỏ + menu xanh thông
    dict(k='le-giangsinh', ten='Giáng sinh', toi=False, p='#B91C1C', ph='#991B1B', ac='#15803D', bg='#FBFAF7', mat='#FFFFFF', vien='#E7DED6',
         sb='#123F26', sbc='#D5EBDD', chu='#231F1C', phu='#4E4741', mo='#69615A', sbd='#FCA5A5',
         chart=['#B91C1C', '#15803D', '#D4A017', '#1D4ED8', '#7C3AED', '#78716C', '#FCA5A5', '#14532D']),
    # Năm mới – Tết Dương lịch (30/12 → 2/1): vàng kim trên menu xanh đêm
    dict(k='le-namoi', ten='Năm mới', toi=False, p='#B7791F', ph='#975A16', ac='#1D4ED8', bg='#FBFAF6', mat='#FFFFFF', vien='#E8E0CC',
         sb='#0B1B3F', sbc='#D3DCF0', chu='#1F2230', phu='#4A4E60', mo='#62677A', sbd='#FCD34D',
         chart=['#B7791F', '#1D4ED8', '#DC2626', '#059669', '#7C3AED', '#6B7280', '#FCD34D', '#1E3A8A']),
]

def khoi(t):
    k, toi = t['k'], t['toi']
    brand, mat, bg = t['p'], t['mat'], t['bg']
    if not toi:
        P = brand if tp(brand, '#FFFFFF') >= 4.6 else dam(brand)                      # chữ / nền nút, ≥ AA trên trắng
        PH = t['ph'] if (P == brand and tp(t['ph'], '#FFFFFF') >= 4.6) else dam(P, muc=6.4)   # hover đậm hơn P
        if t.get('pc'): P, PH = t['pc'], t['pch']   # màu chính dưới AA: dùng đúng sắc hover yêu cầu (đạt AA) làm màu mang chữ
        L = tron(brand, '#FFFFFF', 0.16); S = tron(brand, '#FFFFFF', 0.07); HOV = tron(brand, mat, 0.05)
        INK = dam(brand, L, 6.5); ON = '#FFFFFF'
        vien2 = tron('#000000', t['vien'], 0.10)
        sb2 = tron('#FFFFFF', t['sb'], 0.07)
    else:
        P = brand; PH = t['ph']; ON = t.get('on', '#0F172A')
        L = rgba(brand, '.22'); S = rgba(brand, '.10'); HOV = tron(brand, mat, 0.07)
        INK = sang(brand, tron(brand, mat, 0.22), 6.5)
        vien2 = tron('#FFFFFF', t['vien'], 0.08)
        sb2 = tron('#FFFFFF', t['sb'], 0.06)
    ac = t['ac']; ac_chu = ac if tp(ac, mat) >= 4.6 else (dam(ac, mat) if not toi else sang(ac, mat))
    soft = rgba(brand, '.10')
    o = []
    w = o.append
    sel = 'html[data-theme-key="%s"]' % k
    w('/* ---------- %s (%s) ---------- */' % (t['ten'], 'tối' if toi else 'sáng'))
    w('%s {' % sel)
    w('    /* màu chính: gốc %s (tương phản %s trên %s); mang chữ / nền nút %s (%.2f:1) */' % (brand, '%.2f:1' % tp(brand, mat), mat, P, tp(P, mat)))
    w('    --primary-brand: %s; --primary-soft-base: %s;' % (brand, brand))
    w('    --primary-color: %s; --primary: %s; --bs-primary: %s; --color-primary: %s; --brand-color: %s; --color-title: %s;' % ((P,) * 6))
    w('    --button-primary: %s; --button-primary-bg: %s; --font-color-link: %s; --nav-link-active: %s; --text-color-dropdown-active: %s;' % ((P,) * 5))
    w('    --primary-hover: %s; --primary-color-dark: %s; --color-primary-hover: %s; --color-primary-dark: %s;' % ((PH,) * 4))
    w('    --button-primary-hover: %s; --button-primary-border: %s; --nav-link-active-hover: %s;' % ((PH,) * 3))
    w('    --primary-light: %s; --primary-color-soft-2: %s; --color-primary-light: %s; --menu-select-bg: %s;' % ((L,) * 4))
    w('    --primary-subtle: %s; --primary-color-soft: %s; --bg-color-dropdown-active: %s;' % ((S,) * 3))
    w('    --primary-on-light: %s; --primary-color-ink: %s; --button-primary-ink: %s;   /* chữ trên nền nhạt %.2f:1 */' % (INK, INK, INK, tp(INK, L if not toi else tron(brand, mat, 0.22))))
    w('    --primary-color-contrast: %s; --button-primary-text: %s; --nav-link-active-text: %s;   /* chữ trên nút %.2f:1 */' % (ON, ON, ON, tp(ON, P)))
    w('    --primary-color-light: %s; --color-secondary: %s; --hover-color: %s; --color-border-tab: %s;' % (brand, brand, brand, brand))
    w('    --card-border: %s; --card-border-active: %s; --card-hover-background: %s;' % (rgba(brand, '.10'), rgba(brand, '.32'), rgba(brand, '.04')))
    w('    --logo-1: %s; --logo-2: %s; --logo-menu-1: %s; --logo-menu-2: %s;' % (brand, PH, brand, t['sbc']))
    w('    /* nhấn phụ (accent của bảng màu yêu cầu). KHÔNG dùng tên --accent: Metronic v9 (styles.css, nạp toàn cục) dùng var(--accent) 88 chỗ làm')
    w('       NỀN HOVER XÁM (zinc-100) → đặt --accent = màu nhấn sẽ tô sai hover Metronic. Dùng --accent-color (nền/viền), --accent-chu (chữ ≥ AA), --accent-soft. */')
    w('    --accent-color: %s; --accent-chu: %s; --accent-soft: %s;' % (ac, ac_chu, rgba(ac, '.12')))
    w('    /* nền / viền / chữ */')
    w('    --bg-body: %s; --bg-color: %s; --bs-bg-toolbar: %s; --bg-nav-color: %s; --color-light: %s;' % ((bg,) * 5))
    w('    --bg-card: %s; --bg-color-white: %s; --bg-color-modal: %s; --bg-color-second: %s; --bg-color-grid: %s; --color-white: %s; --bs-bg-section: %s;' % ((mat,) * 7))
    w('    --border-color: %s; --border-color-grid: %s; --border-color-second: %s; --border-color-filter: %s; --pager-bg: %s;' % (t['vien'], t['vien'], vien2, vien2, vien2))
    w('    --text-main: %s; --text-color: %s; --text-title-color: %s; --bs-color-input: %s; --text-color-dropdown-menu: %s; --color-dark: %s; --color-brand-text: %s;' % ((t['chu'],) * 7))
    w('    --color-label: %s; --text-color-header: %s; --color-header-link: %s; --header-foreground: %s;   /* chữ phụ %.2f:1 trên nền trang */' % (t['phu'], t['phu'], t['phu'], t['chu'], tp(t['phu'], bg)))
    w('    --text-muted: %s; --text-color-1: %s; --font-color: %s;   /* chữ mờ %.2f:1 trên nền trang, %.2f:1 trên thẻ */' % (t['mo'], t['mo'], t['mo'], tp(t['mo'], bg), tp(t['mo'], mat)))
    w('    --shadow-soft: %s;' % ('0 1px 2px rgba(0, 0, 0, 0.04), 0 4px 14px rgba(0, 0, 0, 0.06)' if not toi else '0 1px 2px rgba(0, 0, 0, 0.4), 0 6px 18px rgba(0, 0, 0, 0.35)'))
    w('    /* menu trái %s — quy tắc thành phần: sb-theme-chuan.css mục 15 (html[data-sb-menu-toi]) */' % ('SÁNG (không gắn data-sb-menu-toi)' if t.get('menuSang') else 'nền tối'))
    w('    --bs-bg-menu-left: %s; --bs-bg-menu-left-second: %s; --text-color-bg-menu: %s; --text-color-select-bg-menu: %s; --navbar-bg: %s;' % (t['sb'], sb2, t['sbc'], t['sbd'], t['sb']))
    w('    /* chữ menu %.2f:1 trên nền menu */' % tp(t['sbc'], t['sb']))
    w('    /* trạng thái (cố định mọi theme) */')
    w('    --success-color: #16A34A; --color-success: #16A34A; --button-success: #16A34A; --button-success-hover: #15803D; --button-success-border: #15803D;')
    w('    --warning-color: #D97706; --color-warning: #D97706; --button-warning: #F59E0B; --button-warning-hover: #D97706; --button-warning-border: #D97706; --button-warning-text: #3A2A0C;')
    w('    --danger-color: #DC2626; --color-danger: #DC2626; --button-danger: #DC2626; --button-danger-hover: #B91C1C; --button-danger-border: #B91C1C;')
    w('    --color-info: #0284C7; --button-info: #0369A1; --button-info-hover: #075985; --button-info-border: #075985;')
    w('    --button-secondary: #64748B; --button-secondary-bg: #64748B; --button-secondary-hover: #334155; --button-secondary-border: #334155;')
    w('    --button-dark: #0F172A; --button-dark-hover: #020617; --button-dark-border: #020617;')
    if not toi:
        w('    --success-bg: #DCFCE7; --color-success-bg: #DCFCE7; --color-success-text: #15803D;')
        w('    --warning-bg: #FEF3C7; --color-warning-bg: #FEF3C7; --color-warning-text: #92400E;')
        w('    --danger-bg: #FEE2E2; --color-danger-bg: #FEE2E2; --color-danger-text: #B91C1C;')
        w('    --color-info-bg: #E0F2FE; --color-info-text: #075985;')
        w('    --button-light: %s; --button-light-hover: %s; --button-light-border: %s; --button-light-text: %s;' % (bg, L, t['vien'], INK))
    w('    --status-new: #0369A1; --status-in-progress: #0369A1; --status-assigned: #16A34A; --status-completed: #15803D; --status-pending-approval: #D97706; --status-error: #DC2626; --status-overdue: #B91C1C;')
    w('    --chart-1: %s; --chart-2: %s; --chart-3: %s; --chart-4: %s; --chart-5: %s; --chart-6: %s; --chart-7: %s; --chart-8: %s;' % tuple(t['chart']))
    w('}')
    if not toi:
        # người dùng bật Nền Tối với bộ sáng: chữ nhấn phụ sáng lên (bề mặt tối sb-khung ~#181B21)
        w('%s[data-sb-giaodien="toi"] { --accent-chu: %s; }' % (sel, sang(ac, '#1B1F26', 4.8)))
    if toi:
        # bề mặt chế độ Tối (sb-khung.css mục 9 đọc --sbt-*): lấy đúng bảng màu yêu cầu thay vì pha từ màu chính
        w('%s[data-sb-giaodien="toi"] {' % sel)
        w('    --sbt-nen: %s; --sbt-mat: %s; --sbt-mat2: %s; --sbt-menu: %s;' % (bg, mat, tron('#FFFFFF', mat, 0.04), t['sb']))
        w('    --sbt-vien: %s; --sbt-vien2: %s; --sbt-hover: %s;' % (t['vien'], tron('#000000', t['vien'], 0.12), HOV))
        w('    --sbt-chu: %s; --sbt-chu2: %s; --sbt-chu3: %s; --sbt-nhan: %s;' % (t['chu'], t['mo'], tron(t['mo'], mat, 0.75), brand))
        w('    --bs-bg-menu-left: %s; --text-color-bg-menu: %s; --text-color-select-bg-menu: %s;' % (t['sb'], t['sbc'], t['sbd']))
        w('    --primary-color-contrast: %s; --button-primary-text: %s; --nav-link-active-text: %s;' % (ON, ON, ON))
        w('}')
    if t.get('hc'):
        # tương phản cao: viền ô nhập / thẻ / bảng đậm, gạch chân liên kết, khung tiêu điểm 3px dễ thấy khi dùng bàn phím
        w('%s body :is(.form-control, .form-select, .k-input, .k-picker, .k-textbox, .card, .k-grid, .table) { border-color: #595959 !important; }' % sel)
        w('%s body :is(.k-grid td, .k-grid th, .table td, .table th) { border-color: #8C8C8C !important; }' % sel)
        w('%s body main a:not(.btn):not(.nav-link):not(.k-button):not([role="tab"]):not(.dropdown-item) { text-decoration: underline; }' % sel)
        w('%s body :focus-visible { outline: 3px solid #000 !important; outline-offset: 2px !important; box-shadow: 0 0 0 5px #FFE14D !important; }' % sel)
    return '\n'.join(o)

def main():
    css = sys.argv[1] if len(sys.argv) > 1 else '.'
    dau = ('/* =====================================================================================================\n'
           '   MULTI-THEME 20 BỘ MÀU + 7 BỘ NGÀY LỄ (12/12/2026) — SINH BẰNG DOCUMENTS/HeThong/theme_bomau5_12-12.py, ĐỪNG SỬA TAY (chạy lại script để đổi)\n'
           '   Khoá: emerald (mặc định cho người chưa chọn; thay «Enterprise Green» xanhla) · teal · indigo · ocean · dark-mint (tối)\n'
           '   + 12/12 bổ sung (hệ thiết kế hãng lớn, chỉ bảng màu): carbon-dark (tối) · sap-fiori · material (menu sáng) · odoo · tuong-phan-cao.\n'
           '   html[data-theme-key="<khoá>"] + html[data-theme="<khoá>"] (_Layout gán trong <head> trước khi vẽ body); lưu localStorage\n'
           '   «erp_user_theme» + «chosenTheme». Tệp này chỉ khai báo BIẾN (bộ biến chuẩn cũ, nên mọi màn đã gỡ mã cứng ăn theo);\n'
           '   biến tên mới (--primary, --bg-main, --bg-surface, --bg-hover, --bg-sidebar, --text-sidebar…), nhãn pastel, transition,\n'
           '   hover hàng bảng, menu trái nền tối: sb-theme-chuan.css mục 15. Không đổi phông/cỡ chữ/bo góc/chiều cao.\n'
           '   ===================================================================================================== */\n'
           "@font-face { font-family: UTMBebas; src: url(/fonts/UTMBebas.ttf) format('truetype') }\n\n")
    noi = dau + '\n\n'.join(khoi(t) for t in T) + '\n'
    p = os.path.join(css, 'theme-bomau5.css')
    with open(p, 'w', encoding='utf-8', newline='\r\n') as f: f.write('﻿' + noi)
    print('ghi', p)
    for t in T:
        print('%-15s chữ menu %.2f  mục chọn %.2f  chữ phụ %.2f  chữ mờ nền %.2f thẻ %.2f  chữ chính %.2f' % (t['k'], tp(t['sbc'], t['sb']), tp(t['sbd'], t['sb']), tp(t['phu'], t['bg']), tp(t['mo'], t['bg']), tp(t['mo'], t['mat']), tp(t['chu'], t['mat'])))

if __name__ == '__main__':
    main()

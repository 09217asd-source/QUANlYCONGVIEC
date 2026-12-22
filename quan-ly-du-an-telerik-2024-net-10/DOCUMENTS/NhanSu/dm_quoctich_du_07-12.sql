/* 07/12/2026 — BỔ SUNG ĐỦ QUỐC TỊCH vào DM_QUOCTICH (chủ dự án «bổ sung quốc tịch cho đủ luôn», sau tôn giáo).
   Trước: 107 dòng (Id 1–107, Việt Nam Id 9 mặc định). Thêm 92 nước thành viên Liên Hợp Quốc còn thiếu + Tòa Thánh Vatican + «Không quốc tịch»
   → đủ 193 nước LHQ + Vatican + Palestine + Đài Loan (đã có) + «Không quốc tịch». Id mới = MAX(Id)+1… (Id là int, không identity).
   Giữ nguyên Id + dòng cũ (Việt Nam đang gắn hồ sơ); KHÔNG xoá dòng nào (Anh / Scotland / Wales / Bắc Ireland giữ như cũ).
   Sửa nhẹ dòng cũ: bỏ khoảng trắng/NBSP thừa (« Lào», «Bắc Mỹ »…), «Tazania» → Tanzania, «Ai-cập» → Ai Cập, «Nhật» → Nhật Bản;
   khu vực bị đảo: Canada / Mexico / Mỹ → «Bắc Mỹ» (6), Cuba / Guatemala / Jamaica → «Trung Mỹ và Caribe» (7).
   Khu vực + IntOrder (thứ tự nhóm) theo cách đang dùng. Idempotent (khớp theo TenNuoc_TiengAnh). Sao lưu _bk_DM_QUOCTICH_20261207; phục hồi cuối tệp.
   Đã chạy: DEV 07/12/2026 ✓ (201 dòng, Id 108–201 mới, tên/khu vực không trùng, chạy lại không đổi) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; 201 dòng, Id mới 108–201, Việt Nam Id 9 mặc định 198 hồ sơ không đổi, sao lưu 107 dòng)
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_DM_QUOCTICH_20261207') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_DM_QUOCTICH_20261207 FROM dbo.DM_QUOCTICH;

-- 1. Chuẩn hoá dòng cũ
UPDATE dbo.DM_QUOCTICH SET KhuVuc = LTRIM(RTRIM(REPLACE(KhuVuc, NCHAR(160), N' '))), NgaySua = GETDATE(), NguoiSua = 'claude:quoctich'
WHERE KhuVuc <> LTRIM(RTRIM(REPLACE(KhuVuc, NCHAR(160), N' '))) OR KhuVuc LIKE N'%' + NCHAR(160) + N'%';
UPDATE dbo.DM_QUOCTICH SET TenNuoc_TiengViet = LTRIM(RTRIM(TenNuoc_TiengViet)), NgaySua = GETDATE(), NguoiSua = 'claude:quoctich'
WHERE TenNuoc_TiengViet <> LTRIM(RTRIM(TenNuoc_TiengViet)) OR DATALENGTH(TenNuoc_TiengViet) <> DATALENGTH(LTRIM(RTRIM(TenNuoc_TiengViet)));
UPDATE dbo.DM_QUOCTICH SET TenNuoc_TiengViet = N'Tanzania', NgaySua = GETDATE(), NguoiSua = 'claude:quoctich' WHERE TenNuoc_TiengAnh = N'Tanzania' AND TenNuoc_TiengViet = N'Tazania';
UPDATE dbo.DM_QUOCTICH SET TenNuoc_TiengViet = N'Ai Cập', NgaySua = GETDATE(), NguoiSua = 'claude:quoctich' WHERE TenNuoc_TiengAnh = N'Egypt' AND TenNuoc_TiengViet = N'Ai-cập';
UPDATE dbo.DM_QUOCTICH SET TenNuoc_TiengViet = N'Nhật Bản', NgaySua = GETDATE(), NguoiSua = 'claude:quoctich' WHERE TenNuoc_TiengAnh = N'Japan' AND TenNuoc_TiengViet = N'Nhật';
UPDATE dbo.DM_QUOCTICH SET KhuVuc = N'Bắc Mỹ', IntOrder = 6, NgaySua = GETDATE(), NguoiSua = 'claude:quoctich'
WHERE TenNuoc_TiengAnh IN (N'Canada', N'Mexico', N'United States') AND (KhuVuc <> N'Bắc Mỹ' OR ISNULL(IntOrder, 0) <> 6);
UPDATE dbo.DM_QUOCTICH SET KhuVuc = N'Trung Mỹ và Caribe', IntOrder = 7, NgaySua = GETDATE(), NguoiSua = 'claude:quoctich'
WHERE TenNuoc_TiengAnh IN (N'Cuba', N'Guatemala', N'Jamaica') AND (KhuVuc <> N'Trung Mỹ và Caribe' OR ISNULL(IntOrder, 0) <> 7);

-- 2. Thêm nước còn thiếu
DECLARE @ds TABLE (Stt int, TenGoi nvarchar(200), Vi nvarchar(200), En nvarchar(200), KhuVuc nvarchar(100), Nhom int);
INSERT INTO @ds VALUES
 (1,N'Bruneian',N'Brunei',N'Brunei',N'Đông Nam Á',1),
 (2,N'Timorese',N'Đông Timor',N'Timor-Leste',N'Đông Nam Á',1),
 (3,N'Liechtensteiner',N'Liechtenstein',N'Liechtenstein',N'Tây Âu',3),
 (4,N'Luxembourger',N'Luxembourg',N'Luxembourg',N'Tây Âu',3),
 (5,N'Monegasque',N'Monaco',N'Monaco',N'Tây Âu',3),
 (6,N'Andorran',N'Andorra',N'Andorra',N'Nam Âu',4),
 (7,N'Bosnian / Herzegovinian',N'Bosnia và Herzegovina',N'Bosnia and Herzegovina',N'Nam Âu',4),
 (8,N'Maltese',N'Malta',N'Malta',N'Nam Âu',4),
 (9,N'Montenegrin',N'Montenegro',N'Montenegro',N'Nam Âu',4),
 (10,N'Macedonian',N'Bắc Macedonia',N'North Macedonia',N'Nam Âu',4),
 (11,N'Sammarinese',N'San Marino',N'San Marino',N'Nam Âu',4),
 (12,N'Vatican',N'Tòa Thánh Vatican',N'Vatican City',N'Nam Âu',4),
 (13,N'Moldovan',N'Moldova',N'Moldova',N'Đông Âu',5),
 (14,N'Antiguan / Barbudan',N'Antigua và Barbuda',N'Antigua and Barbuda',N'Trung Mỹ và Caribe',7),
 (15,N'Bahamian',N'Bahamas',N'Bahamas',N'Trung Mỹ và Caribe',7),
 (16,N'Barbadian',N'Barbados',N'Barbados',N'Trung Mỹ và Caribe',7),
 (17,N'Belizean',N'Belize',N'Belize',N'Trung Mỹ và Caribe',7),
 (18,N'Costa Rican',N'Costa Rica',N'Costa Rica',N'Trung Mỹ và Caribe',7),
 (19,N'Dominican (Dominica)',N'Dominica',N'Dominica',N'Trung Mỹ và Caribe',7),
 (20,N'Dominican (Dominican Republic)',N'Cộng hòa Dominica',N'Dominican Republic',N'Trung Mỹ và Caribe',7),
 (21,N'Salvadoran',N'El Salvador',N'El Salvador',N'Trung Mỹ và Caribe',7),
 (22,N'Grenadian',N'Grenada',N'Grenada',N'Trung Mỹ và Caribe',7),
 (23,N'Haitian',N'Haiti',N'Haiti',N'Trung Mỹ và Caribe',7),
 (24,N'Honduran',N'Honduras',N'Honduras',N'Trung Mỹ và Caribe',7),
 (25,N'Nicaraguan',N'Nicaragua',N'Nicaragua',N'Trung Mỹ và Caribe',7),
 (26,N'Panamanian',N'Panama',N'Panama',N'Trung Mỹ và Caribe',7),
 (27,N'Kittitian / Nevisian',N'Saint Kitts và Nevis',N'Saint Kitts and Nevis',N'Trung Mỹ và Caribe',7),
 (28,N'Saint Lucian',N'Saint Lucia',N'Saint Lucia',N'Trung Mỹ và Caribe',7),
 (29,N'Vincentian',N'Saint Vincent và Grenadines',N'Saint Vincent and the Grenadines',N'Trung Mỹ và Caribe',7),
 (30,N'Trinidadian / Tobagonian',N'Trinidad và Tobago',N'Trinidad and Tobago',N'Trung Mỹ và Caribe',7),
 (31,N'Chilean',N'Chile',N'Chile',N'Nam Mỹ',8),
 (32,N'Colombian',N'Colombia',N'Colombia',N'Nam Mỹ',8),
 (33,N'Ecuadorian',N'Ecuador',N'Ecuador',N'Nam Mỹ',8),
 (34,N'Guyanese',N'Guyana',N'Guyana',N'Nam Mỹ',8),
 (35,N'Paraguayan',N'Paraguay',N'Paraguay',N'Nam Mỹ',8),
 (36,N'Peruvian',N'Peru',N'Peru',N'Nam Mỹ',8),
 (37,N'Surinamese',N'Suriname',N'Suriname',N'Nam Mỹ',8),
 (38,N'Uruguayan',N'Uruguay',N'Uruguay',N'Nam Mỹ',8),
 (39,N'Venezuelan',N'Venezuela',N'Venezuela',N'Nam Mỹ',8),
 (40,N'Armenian',N'Armenia',N'Armenia',N'Tây Á',9),
 (41,N'Azerbaijani',N'Azerbaijan',N'Azerbaijan',N'Tây Á',9),
 (42,N'Bahraini',N'Bahrain',N'Bahrain',N'Tây Á',9),
 (43,N'Omani',N'Oman',N'Oman',N'Tây Á',9),
 (44,N'Qatari',N'Qatar',N'Qatar',N'Tây Á',9),
 (45,N'Emirati',N'Các Tiểu vương quốc Ả Rập Thống nhất',N'United Arab Emirates',N'Tây Á',9),
 (46,N'Bhutanese',N'Bhutan',N'Bhutan',N'Nam và Trung Á',10),
 (47,N'Kyrgyz',N'Kyrgyzstan',N'Kyrgyzstan',N'Nam và Trung Á',10),
 (48,N'Maldivian',N'Maldives',N'Maldives',N'Nam và Trung Á',10),
 (49,N'Tajik',N'Tajikistan',N'Tajikistan',N'Nam và Trung Á',10),
 (50,N'Turkmen',N'Turkmenistan',N'Turkmenistan',N'Nam và Trung Á',10),
 (51,N'Uzbek',N'Uzbekistan',N'Uzbekistan',N'Nam và Trung Á',10),
 (52,N'I-Kiribati',N'Kiribati',N'Kiribati',N'Châu Úc và Thái Bình Dương',12),
 (53,N'Marshallese',N'Quần đảo Marshall',N'Marshall Islands',N'Châu Úc và Thái Bình Dương',12),
 (54,N'Micronesian',N'Micronesia',N'Micronesia',N'Châu Úc và Thái Bình Dương',12),
 (55,N'Nauruan',N'Nauru',N'Nauru',N'Châu Úc và Thái Bình Dương',12),
 (56,N'Palauan',N'Palau',N'Palau',N'Châu Úc và Thái Bình Dương',12),
 (57,N'Papua New Guinean',N'Papua New Guinea',N'Papua New Guinea',N'Châu Úc và Thái Bình Dương',12),
 (58,N'Samoan',N'Samoa',N'Samoa',N'Châu Úc và Thái Bình Dương',12),
 (59,N'Solomon Islander',N'Quần đảo Solomon',N'Solomon Islands',N'Châu Úc và Thái Bình Dương',12),
 (60,N'Tongan',N'Tonga',N'Tonga',N'Châu Úc và Thái Bình Dương',12),
 (61,N'Tuvaluan',N'Tuvalu',N'Tuvalu',N'Châu Úc và Thái Bình Dương',12),
 (62,N'Ni-Vanuatu',N'Vanuatu',N'Vanuatu',N'Châu Úc và Thái Bình Dương',12),
 (63,N'Beninese',N'Benin',N'Benin',N'Bắc và Tây Phi',13),
 (64,N'Burkinabé',N'Burkina Faso',N'Burkina Faso',N'Bắc và Tây Phi',13),
 (65,N'Cabo Verdean',N'Cabo Verde',N'Cabo Verde',N'Bắc và Tây Phi',13),
 (66,N'Gambian',N'Gambia',N'Gambia',N'Bắc và Tây Phi',13),
 (67,N'Guinean',N'Guinea',N'Guinea',N'Bắc và Tây Phi',13),
 (68,N'Bissau-Guinean',N'Guinea-Bissau',N'Guinea-Bissau',N'Bắc và Tây Phi',13),
 (69,N'Liberian',N'Liberia',N'Liberia',N'Bắc và Tây Phi',13),
 (70,N'Malian',N'Mali',N'Mali',N'Bắc và Tây Phi',13),
 (71,N'Mauritanian',N'Mauritania',N'Mauritania',N'Bắc và Tây Phi',13),
 (72,N'Nigerien',N'Niger',N'Niger',N'Bắc và Tây Phi',13),
 (73,N'Senegalese',N'Senegal',N'Senegal',N'Bắc và Tây Phi',13),
 (74,N'Sierra Leonean',N'Sierra Leone',N'Sierra Leone',N'Bắc và Tây Phi',13),
 (75,N'Togolese',N'Togo',N'Togo',N'Bắc và Tây Phi',13),
 (76,N'Burundian',N'Burundi',N'Burundi',N'Đông Phi',14),
 (77,N'Comorian',N'Comoros',N'Comoros',N'Đông Phi',14),
 (78,N'Djiboutian',N'Djibouti',N'Djibouti',N'Đông Phi',14),
 (79,N'Eritrean',N'Eritrea',N'Eritrea',N'Đông Phi',14),
 (80,N'Mauritian',N'Mauritius',N'Mauritius',N'Đông Phi',14),
 (81,N'Rwandan',N'Rwanda',N'Rwanda',N'Đông Phi',14),
 (82,N'Seychellois',N'Seychelles',N'Seychelles',N'Đông Phi',14),
 (83,N'South Sudanese',N'Nam Sudan',N'South Sudan',N'Đông Phi',14),
 (84,N'Cameroonian',N'Cameroon',N'Cameroon',N'Nam và Trung Phi',15),
 (85,N'Central African',N'Cộng hòa Trung Phi',N'Central African Republic',N'Nam và Trung Phi',15),
 (86,N'Chadian',N'Chad',N'Chad',N'Nam và Trung Phi',15),
 (87,N'Congolese (Republic of the Congo)',N'Cộng hòa Congo',N'Republic of the Congo',N'Nam và Trung Phi',15),
 (88,N'Equatoguinean',N'Guinea Xích Đạo',N'Equatorial Guinea',N'Nam và Trung Phi',15),
 (89,N'Swazi',N'Eswatini',N'Eswatini',N'Nam và Trung Phi',15),
 (90,N'Gabonese',N'Gabon',N'Gabon',N'Nam và Trung Phi',15),
 (91,N'Basotho',N'Lesotho',N'Lesotho',N'Nam và Trung Phi',15),
 (92,N'Malawian',N'Malawi',N'Malawi',N'Nam và Trung Phi',15),
 (93,N'São Toméan',N'São Tomé và Príncipe',N'Sao Tome and Principe',N'Nam và Trung Phi',15),
 (94,N'Stateless',N'Không quốc tịch',N'Stateless',N'Khác',99);

DECLARE @max int = (SELECT ISNULL(MAX(Id), 0) FROM dbo.DM_QUOCTICH);
INSERT INTO dbo.DM_QUOCTICH (Id, TenGoi, TenNuoc_TiengViet, TenNuoc_TiengAnh, KhuVuc, NgayTao, NguoiTao, IsActived, IsDeleted, IntOrder, IsDefault)
SELECT @max + ROW_NUMBER() OVER (ORDER BY s.Stt), s.TenGoi, s.Vi, s.En, s.KhuVuc, GETDATE(), 'claude:quoctich', 1, 0, s.Nhom, 0
FROM @ds s
WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_QUOCTICH d WHERE d.TenNuoc_TiengAnh = s.En);

COMMIT;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.DM_QUOCTICH WHERE NguoiTao = 'claude:quoctich' AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.QuocTichId = DM_QUOCTICH.Id);
UPDATE d SET TenNuoc_TiengViet = b.TenNuoc_TiengViet, KhuVuc = b.KhuVuc, IntOrder = b.IntOrder, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
FROM dbo.DM_QUOCTICH d JOIN dbo._bk_DM_QUOCTICH_20261207 b ON b.Id = d.Id;
*/

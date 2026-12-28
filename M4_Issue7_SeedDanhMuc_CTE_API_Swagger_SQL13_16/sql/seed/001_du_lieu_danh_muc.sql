USE [dt4hocphan];
GO

-- Nap 6 khoa dao tao
INSERT INTO dbo.khoa (ma_khoa, ten_khoa, email_lien_he, so_dien_thoai)
SELECT v.ma_khoa, v.ten_khoa, v.email_lien_he, v.so_dien_thoai
FROM (VALUES
    (N'CNTT', N'Khoa Công nghệ thông tin', N'cntt@dt4.edu.vn', N'02438541001'),
    (N'HTTT', N'Khoa Hệ thống thông tin', N'httt@dt4.edu.vn', N'02438541002'),
    (N'KTPM', N'Khoa Kỹ thuật phần mềm', N'ktpm@dt4.edu.vn', N'02438541003'),
    (N'ATTT', N'Khoa An toàn thông tin', N'attt@dt4.edu.vn', N'02438541004'),
    (N'KHDL', N'Khoa Khoa học dữ liệu', N'khdl@dt4.edu.vn', N'02438541005'),
    (N'KTMT', N'Khoa Kỹ thuật máy tính', N'ktmt@dt4.edu.vn', N'02438541006')
) AS v(ma_khoa, ten_khoa, email_lien_he, so_dien_thoai)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.khoa k WHERE k.ma_khoa = v.ma_khoa
);
GO

-- Nap 10 nganh hoc thuoc cac khoa
INSERT INTO dbo.nganh_hoc (ma_nganh, ten_nganh, khoa_id, tong_tin_chi_yeu_cau)
SELECT v.ma_nganh, v.ten_nganh, k.id, v.tong_tin_chi
FROM (VALUES
    (N'75DCHT', N'Hệ thống thông tin quản lý', N'HTTT', 135),
    (N'75DCTM', N'Thương mại điện tử', N'HTTT', 132),
    (N'75DCCN', N'Công nghệ thông tin', N'CNTT', 140),
    (N'75DCKH', N'Khoa học máy tính', N'CNTT', 140),
    (N'75DCEN', N'Kỹ thuật phần mềm', N'KTPM', 142),
    (N'75DCUD', N'Phát triển ứng dụng doanh nghiệp', N'KTPM', 138),
    (N'75DCAT', N'An toàn thông tin', N'ATTT', 140),
    (N'75DCMM', N'Mạng máy tính và bảo mật', N'ATTT', 138),
    (N'75DCDL', N'Khoa học dữ liệu và AI', N'KHDL', 140),
    (N'75DCKT', N'Kỹ thuật máy tính nhúng', N'KTMT', 142)
) AS v(ma_nganh, ten_nganh, ma_khoa, tong_tin_chi)
INNER JOIN dbo.khoa k ON k.ma_khoa = v.ma_khoa
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.nganh_hoc nh WHERE nh.ma_nganh = v.ma_nganh
);
GO

-- Nap 8 muc thang diem quy doi chuan tin chi cua Truong DH Cong nghe GTVT (A, B+, B, C+, C, D+, D, F)
DELETE FROM dbo.thang_diem WHERE diem_chu = N'A+';

MERGE dbo.thang_diem AS dich
USING (VALUES
    (N'A',  8.50, 10.00, 4.00, 1),
    (N'B+', 8.00,  8.49, 3.50, 1),
    (N'B',  7.00,  7.99, 3.00, 1),
    (N'C+', 6.50,  6.99, 2.50, 1),
    (N'C',  5.50,  6.49, 2.00, 1),
    (N'D+', 5.00,  5.49, 1.50, 1),
    (N'D',  4.00,  4.99, 1.00, 1),
    (N'F',  0.00,  3.99, 0.00, 0)
) AS nguon(diem_chu, diem_toi_thieu, diem_toi_da, diem_he_4, dat_mon)
ON dich.diem_chu = nguon.diem_chu
WHEN MATCHED THEN
    UPDATE SET
        diem_toi_thieu = nguon.diem_toi_thieu,
        diem_toi_da = nguon.diem_toi_da,
        diem_he_4 = nguon.diem_he_4,
        dat_mon = nguon.dat_mon
WHEN NOT MATCHED THEN
    INSERT (diem_chu, diem_toi_thieu, diem_toi_da, diem_he_4, dat_mon)
    VALUES (nguon.diem_chu, nguon.diem_toi_thieu, nguon.diem_toi_da, nguon.diem_he_4, nguon.dat_mon);
GO

-- Nap 6 hoc ky (5 hoc ky da ket thuc va 1 hoc ky dang mo dang ky)
INSERT INTO dbo.hoc_ky (
    ma_hoc_ky, ten_hoc_ky, nam_hoc_bat_dau, nam_hoc_ket_thuc, thu_tu_hoc_ky,
    ngay_bat_dau, ngay_ket_thuc, han_bat_dau_dang_ky, han_ket_thuc_dang_ky,
    so_tin_chi_toi_da, dang_mo_dang_ky
)
SELECT
    v.ma_hoc_ky, v.ten_hoc_ky, v.nam_bd, v.nam_kt, v.thu_tu,
    v.ngay_bd, v.ngay_kt, v.han_bd, v.han_kt, v.tc_toi_da, v.dang_mo
FROM (VALUES
    (N'2023_2024_HK1', N'Học kỳ 1 năm học 2023-2024', 2023, 2024, 1, '2023-09-04', '2024-01-14', '2023-08-15T08:00:00', '2023-09-02T23:59:59', 24, 0),
    (N'2023_2024_HK2', N'Học kỳ 2 năm học 2023-2024', 2023, 2024, 2, '2024-01-22', '2024-06-09', '2024-01-02T08:00:00', '2024-01-20T23:59:59', 24, 0),
    (N'2024_2025_HK1', N'Học kỳ 1 năm học 2024-2025', 2024, 2025, 1, '2024-09-02', '2025-01-12', '2024-08-12T08:00:00', '2024-08-31T23:59:59', 24, 0),
    (N'2024_2025_HK2', N'Học kỳ 2 năm học 2024-2025', 2024, 2025, 2, '2025-02-03', '2025-06-15', '2025-01-10T08:00:00', '2025-02-01T23:59:59', 24, 0),
    (N'2025_2026_HK1', N'Học kỳ 1 năm học 2025-2026', 2025, 2026, 1, '2025-09-01', '2026-01-11', '2025-08-10T08:00:00', '2025-08-30T23:59:59', 24, 0),
    (N'2025_2026_HK2', N'Học kỳ 2 năm học 2025-2026', 2025, 2026, 2, '2026-01-26', '2026-06-21', '2025-12-01T00:00:00', '2027-12-31T23:59:59', 24, 1)
) AS v(ma_hoc_ky, ten_hoc_ky, nam_bd, nam_kt, thu_tu, ngay_bd, ngay_kt, han_bd, han_kt, tc_toi_da, dang_mo)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.hoc_ky hk WHERE hk.ma_hoc_ky = v.ma_hoc_ky
);
GO

-- Nap 30 phong hoc vat ly cho cac toa nha A, B, C
;WITH so_thu_tu AS (
    SELECT TOP (30) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects
)
INSERT INTO dbo.phong_hoc (ma_phong, toa_nha, tang, suc_chua, loai_phong, dang_hoat_dong)
SELECT
    CASE
        WHEN n <= 10 THEN CONCAT(N'A', 100 + n)
        WHEN n <= 20 THEN CONCAT(N'B', 200 + (n - 10))
        ELSE CONCAT(N'C', 300 + (n - 20))
    END AS ma_phong,
    CASE
        WHEN n <= 10 THEN N'Nhà A'
        WHEN n <= 20 THEN N'Nhà B'
        ELSE N'Nhà C'
    END AS toa_nha,
    ((n - 1) / 10) + 1 AS tang,
    CASE WHEN n % 5 = 0 THEN 120 ELSE 80 END AS suc_chua,
    CASE
        WHEN n % 3 = 0 THEN N'THUC_HANH'
        WHEN n % 10 = 0 THEN N'HOI_TRUONG'
        ELSE N'LY_THUYET'
    END AS loai_phong,
    1 AS dang_hoat_dong
FROM so_thu_tu s
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.phong_hoc p
    WHERE p.ma_phong = CASE
        WHEN s.n <= 10 THEN CONCAT(N'A', 100 + s.n)
        WHEN s.n <= 20 THEN CONCAT(N'B', 200 + (s.n - 10))
        ELSE CONCAT(N'C', 300 + (s.n - 20))
    END
);
GO

-- Nap 40 hoc phan chuyen nganh
INSERT INTO dbo.hoc_phan (ma_hoc_phan, ten_hoc_phan, khoa_id, so_tin_chi, so_tiet_ly_thuyet, so_tiet_thuc_hanh, trong_so_qua_trinh, mo_ta, dang_ap_dung)
SELECT v.ma_hp, v.ten_hp, k.id, v.tc, v.lt, v.th, v.ts, v.mo_ta, 1
FROM (VALUES
    (N'IT101', N'Nhập môn lập trình',                  N'CNTT', 3, 30, 30, 0.30, N'Cơ bản về tư duy thuật toán và ngôn ngữ lập trình'),
    (N'IT102', N'Kỹ thuật lập trình',                  N'CNTT', 3, 30, 30, 0.30, N'Con trỏ, đệ quy, tệp tin và cấu trúc dữ liệu cơ bản'),
    (N'IT103', N'Toán rời rạc',                        N'CNTT', 3, 45,  0, 0.30, N'Logic mệnh đề, đồ thị và tổ hợp'),
    (N'IT104', N'Kiến trúc máy tính',                  N'KTMT', 3, 30, 15, 0.30, N'Tổ chức CPU, bộ nhớ và tập lệnh'),
    (N'IT105', N'Hệ điều hành',                        N'KTMT', 3, 30, 15, 0.30, N'Tiến trình, đồng bộ hóa và quản lý bộ nhớ'),
    (N'IT106', N'Mạng máy tính',                       N'ATTT', 3, 30, 15, 0.30, N'Mô hình OSI, TCP/IP và định tuyến'),
    (N'IT201', N'Cấu trúc dữ liệu và giải thuật',      N'CNTT', 4, 45, 30, 0.30, N'Cây, đồ thị, bảng băm và giải thuật sắp xếp'),
    (N'IT202', N'Lập trình hướng đối tượng',           N'KTPM', 3, 30, 30, 0.30, N'Đóng gói, kế thừa, đa hình và mẫu thiết kế cơ bản'),
    (N'IT203', N'Cơ sở dữ liệu',                       N'HTTT', 3, 30, 30, 0.30, N'Mô hình quan hệ, đại số quan hệ và SQL'),
    (N'IT204', N'Phân tích thiết kế thuật toán',       N'CNTT', 3, 30, 15, 0.30, N'Chia để trị, quy hoạch động và tham lam'),
    (N'IT205', N'Hệ quản trị cơ sở dữ liệu',           N'HTTT', 3, 30, 30, 0.40, N'T-SQL, chỉ mục, giao dịch, khóa đồng thời và bảo mật'),
    (N'IT206', N'Lập trình Web căn bản',               N'KTPM', 3, 30, 30, 0.40, N'HTML, CSS, JavaScript và giao thức HTTP'),
    (N'IT207', N'An toàn thông tin cơ bản',            N'ATTT', 3, 30, 15, 0.30, N'Mật mã học cơ bản và bảo mật hệ thống'),
    (N'IT208', N'Xác suất thống kê ứng dụng',          N'KHDL', 3, 45,  0, 0.30, N'Biến ngẫu nhiên, ước lượng và kiểm định giả thuyết'),
    (N'IT209', N'Lập trình Python',                    N'KHDL', 3, 30, 30, 0.40, N'Ngôn ngữ Python cho xử lý dữ liệu và backend'),
    (N'IT210', N'Tương tác người máy',                 N'KTPM', 2, 30,  0, 0.40, N'Thiết kế giao diện và trải nghiệm người dùng'),
    (N'IT301', N'Phân tích và thiết kế hệ thống',      N'HTTT', 3, 30, 30, 0.40, N'UML, đặc tả nghiệp vụ và thiết kế kiến trúc'),
    (N'IT302', N'Công nghệ phần mềm',                  N'KTPM', 3, 30, 15, 0.30, N'Quy trình phát triển phần mềm và Agile'),
    (N'IT303', N'Phát triển ứng dụng Web nâng cao',    N'KTPM', 3, 30, 30, 0.40, N'Django REST, OpenAPI và kiến trúc phân tầng'),
    (N'IT304', N'Kiểm thử và đảm bảo chất lượng',      N'KTPM', 3, 30, 15, 0.40, N'Kiểm thử đơn vị, tích hợp và kiểm thử tải'),
    (N'IT305', N'Trí tuệ nhân tạo',                    N'KHDL', 3, 30, 15, 0.30, N'Tìm kiếm heuristic, suy diễn và học máy cơ bản'),
    (N'IT306', N'Phát triển ứng dụng di động',         N'KTPM', 3, 30, 30, 0.40, N'Kiến trúc ứng dụng di động đa nền tảng'),
    (N'IT307', N'Mẫu thiết kế phần mềm',               N'KTPM', 3, 30, 15, 0.40, N'Design patterns và tái cấu trúc mã nguồn'),
    (N'IT308', N'Kho dữ liệu và khai phá dữ liệu',     N'HTTT', 3, 30, 30, 0.30, N'OLAP, ETL và khai phá luật kết hợp'),
    (N'IT309', N'Điện toán đám mây',                   N'KTMT', 3, 30, 15, 0.30, N'Ảo hóa, container Docker và điều phối dịch vụ'),
    (N'IT310', N'An toàn ứng dụng Web',                N'ATTT', 3, 30, 30, 0.40, N'Phòng chống SQL Injection, XSS và CSRF theo OWASP'),
    (N'IT311', N'Hệ thống thông tin doanh nghiệp',     N'HTTT', 3, 30, 15, 0.30, N'ERP, CRM và tích hợp quy trình nghiệp vụ'),
    (N'IT312', N'Lập trình hệ thống nhúng',            N'KTMT', 3, 30, 30, 0.40, N'Vi điều khiển và giao tiếp ngoại vi'),
    (N'IT313', N'Học máy ứng dụng',                    N'KHDL', 3, 30, 30, 0.40, N'Hồi quy, phân lớp và đánh giá mô hình'),
    (N'IT314', N'Quản trị mạng và Linux',              N'ATTT', 3, 15, 30, 0.40, N'Dịch vụ mạng, tường lửa và shell Linux'),
    (N'IT401', N'Kiến trúc phần mềm doanh nghiệp',     N'KTPM', 3, 30, 15, 0.40, N'Microservices, message queue và chịu lỗi'),
    (N'IT402', N'Quản lý dự án công nghệ thông tin',   N'HTTT', 3, 30, 15, 0.40, N'Lập kế hoạch, ước lượng và quản lý rủi ro'),
    (N'IT403', N'Xử lý ngôn ngữ tự nhiên',             N'KHDL', 3, 30, 15, 0.40, N'Phân tích văn bản và mô hình ngôn ngữ'),
    (N'IT404', N'Hệ phân tán',                         N'KTMT', 3, 30, 15, 0.30, N'Đồng thuận phân tán, giao dịch và sao lưu'),
    (N'IT405', N'Chuyên đề hệ thống thông tin',        N'HTTT', 2, 15, 15, 0.40, N'Nghiên cứu triển khai hệ thống thực tế'),
    (N'IT406', N'DevOps và triển khai tự động',        N'KTPM', 3, 15, 30, 0.40, N'CI/CD, Docker Compose và giám sát hệ thống'),
    (N'IT407', N'Thị giác máy tính',                   N'KHDL', 3, 30, 15, 0.40, N'Xử lý ảnh số và nhận dạng đối tượng'),
    (N'IT408', N'Kiểm toán và giám sát an toàn mạng',  N'ATTT', 3, 30, 15, 0.40, N'SIEM, phân tích nhật ký và ứng cứu sự cố'),
    (N'IT409', N'Thực tập tốt nghiệp',                 N'HTTT', 4,  0, 60, 0.50, N'Thực tập thực tế tại doanh nghiệp công nghệ'),
    (N'IT499', N'Khóa luận tốt nghiệp',                N'CNTT', 8,  0,120, 0.50, N'Đề tài nghiên cứu và xây dựng hệ thống hoàn chỉnh')
) AS v(ma_hp, ten_hp, ma_khoa, tc, lt, th, ts, mo_ta)
INNER JOIN dbo.khoa k ON k.ma_khoa = v.ma_khoa
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.hoc_phan hp WHERE hp.ma_hoc_phan = v.ma_hp
);
GO

-- Nap >= 25 quan he tien quyet tao chuoi de quy nhieu bac
INSERT INTO dbo.tien_quyet (hoc_phan_id, hoc_phan_tien_quyet_id, loai_rang_buoc, diem_toi_thieu_dat)
SELECT hp.id, tq.id, v.loai, v.diem
FROM (VALUES
    (N'IT102', N'IT101', N'TIEN_QUYET', 4.00),
    (N'IT201', N'IT102', N'TIEN_QUYET', 4.00),
    (N'IT202', N'IT102', N'TIEN_QUYET', 4.00),
    (N'IT203', N'IT103', N'TIEN_QUYET', 4.00),
    (N'IT204', N'IT201', N'TIEN_QUYET', 4.00),
    (N'IT205', N'IT203', N'TIEN_QUYET', 4.00),
    (N'IT206', N'IT101', N'TIEN_QUYET', 4.00),
    (N'IT207', N'IT106', N'TIEN_QUYET', 4.00),
    (N'IT301', N'IT201', N'TIEN_QUYET', 4.00),
    (N'IT301', N'IT203', N'TIEN_QUYET', 4.00),
    (N'IT302', N'IT202', N'TIEN_QUYET', 4.00),
    (N'IT303', N'IT205', N'TIEN_QUYET', 4.00),
    (N'IT303', N'IT206', N'TIEN_QUYET', 4.00),
    (N'IT304', N'IT302', N'TIEN_QUYET', 4.00),
    (N'IT305', N'IT204', N'TIEN_QUYET', 4.00),
    (N'IT306', N'IT202', N'TIEN_QUYET', 4.00),
    (N'IT307', N'IT202', N'TIEN_QUYET', 5.00),
    (N'IT308', N'IT205', N'TIEN_QUYET', 4.00),
    (N'IT309', N'IT105', N'TIEN_QUYET', 4.00),
    (N'IT310', N'IT206', N'TIEN_QUYET', 4.00),
    (N'IT310', N'IT207', N'SONG_HANH',  4.00),
    (N'IT313', N'IT305', N'TIEN_QUYET', 4.00),
    (N'IT401', N'IT301', N'TIEN_QUYET', 5.00),
    (N'IT402', N'IT302', N'TIEN_QUYET', 4.00),
    (N'IT403', N'IT313', N'TIEN_QUYET', 4.00),
    (N'IT406', N'IT303', N'TIEN_QUYET', 4.00),
    (N'IT406', N'IT309', N'SONG_HANH',  4.00),
    (N'IT499', N'IT401', N'TIEN_QUYET', 5.00),
    (N'IT499', N'IT304', N'TIEN_QUYET', 5.00)
) AS v(ma_hp, ma_tq, loai, diem)
INNER JOIN dbo.hoc_phan hp ON hp.ma_hoc_phan = v.ma_hp
INNER JOIN dbo.hoc_phan tq ON tq.ma_hoc_phan = v.ma_tq
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.tien_quyet x
    WHERE x.hoc_phan_id = hp.id AND x.hoc_phan_tien_quyet_id = tq.id
);
GO

-- Nap tai khoan quan tri vien va bo phan dao tao
INSERT INTO dbo.tai_khoan (ten_dang_nhap, mat_khau_bam, email, ho_ten, so_dien_thoai, vai_tro, dang_hoat_dong)
SELECT v.ten_dn, N'SEED_PLACEHOLDER_HASH', v.email, v.ho_ten, v.sdt, v.vai_tro, 1
FROM (VALUES
    (N'admin',    N'admin@dt4.edu.vn',    N'Đỗ Đức Hải',       N'0901000001', N'QUAN_TRI_VIEN'),
    (N'daotao01', N'daotao01@dt4.edu.vn', N'Nguyễn Thu Hằng',  N'0901000002', N'BO_PHAN_DAO_TAO'),
    (N'daotao02', N'daotao02@dt4.edu.vn', N'Phạm Quang Minh',  N'0901000003', N'BO_PHAN_DAO_TAO')
) AS v(ten_dn, email, ho_ten, sdt, vai_tro)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.tai_khoan tk WHERE tk.ten_dang_nhap = v.ten_dn
);

UPDATE dbo.tai_khoan
SET ho_ten = CASE ten_dang_nhap
    WHEN N'admin' THEN N'Đỗ Đức Hải'
    WHEN N'daotao01' THEN N'Nguyễn Thu Hằng'
    WHEN N'daotao02' THEN N'Phạm Quang Minh'
    ELSE ho_ten
END
WHERE ten_dang_nhap IN (N'admin', N'daotao01', N'daotao02')
  AND ho_ten IN (N'Nguyễn Văn Quản Trị', N'Trần Thị Đào Tạo', N'Lê Minh Học Vụ');
GO

-- Nap 30 tai khoan giang vien va ho so 1-1 giang_vien
;WITH ho_vn AS (
    SELECT * FROM (VALUES
        (0, N'Nguyễn'), (1, N'Trần'), (2, N'Lê'), (3, N'Phạm'), (4, N'Hoàng'),
        (5, N'Phan'), (6, N'Vũ'), (7, N'Đặng'), (8, N'Bùi'), (9, N'Đỗ')
    ) AS t(idx, ten_ho)
),
dem_vn AS (
    SELECT * FROM (VALUES
        (0, N'Văn'), (1, N'Thị'), (2, N'Minh'), (3, N'Hoàng'), (4, N'Quốc'), (5, N'Thanh')
    ) AS t(idx, ten_dem)
),
ten_vn AS (
    SELECT * FROM (VALUES
        (0, N'An'), (1, N'Bình'), (2, N'Cường'), (3, N'Dũng'), (4, N'Hải'),
        (5, N'Hùng'), (6, N'Khang'), (7, N'Lan'), (8, N'Linh'), (9, N'Nam')
    ) AS t(idx, ten_rieng)
),
ds_gv AS (
    SELECT TOP (30) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects
)
INSERT INTO dbo.tai_khoan (ten_dang_nhap, mat_khau_bam, email, ho_ten, so_dien_thoai, vai_tro, dang_hoat_dong)
SELECT
    CONCAT(N'gv', RIGHT(CONCAT(N'000', g.n), 3)),
    N'SEED_PLACEHOLDER_HASH',
    CONCAT(N'gv', RIGHT(CONCAT(N'000', g.n), 3), N'@dt4.edu.vn'),
    CONCAT(h.ten_ho, N' ', d.ten_dem, N' ', t.ten_rieng),
    CONCAT(N'0912', RIGHT(CONCAT(N'000000', g.n), 6)),
    N'GIANG_VIEN',
    1
FROM ds_gv g
INNER JOIN ho_vn h ON h.idx = (g.n - 1) % 10
INNER JOIN dem_vn d ON d.idx = ((g.n - 1) / 3) % 6
INNER JOIN ten_vn t ON t.idx = ((g.n - 1) / 5) % 10
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.tai_khoan tk
    WHERE tk.ten_dang_nhap = CONCAT(N'gv', RIGHT(CONCAT(N'000', g.n), 3))
);
GO

;WITH ds_khoa AS (
    SELECT id, ROW_NUMBER() OVER (ORDER BY id) AS rn FROM dbo.khoa
),
so_khoa AS (
    SELECT COUNT(*) AS tong FROM dbo.khoa
)
INSERT INTO dbo.giang_vien (tai_khoan_id, ma_giang_vien, khoa_id, hoc_vi, chuyen_mon)
SELECT
    tk.id,
    UPPER(tk.ten_dang_nhap),
    dk.id,
    CASE WHEN tk.id % 3 = 0 THEN N'Tiến sĩ' ELSE N'Thạc sĩ' END,
    N'Công nghệ thông tin và Hệ thống'
FROM dbo.tai_khoan tk
CROSS JOIN so_khoa sk
INNER JOIN ds_khoa dk ON dk.rn = ((CAST(SUBSTRING(tk.ten_dang_nhap, 3, 10) AS INT) - 1) % sk.tong) + 1
WHERE tk.vai_tro = N'GIANG_VIEN'
  AND NOT EXISTS (
      SELECT 1 FROM dbo.giang_vien gv WHERE gv.tai_khoan_id = tk.id
  );
GO

-- Nap 1.200 tai khoan sinh vien va ho so 1-1 sinh_vien (100% du lieu gia lap)
;WITH e1 AS (SELECT 1 AS x UNION ALL SELECT 1),
e2 AS (SELECT 1 AS x FROM e1 a CROSS JOIN e1 b),
e4 AS (SELECT 1 AS x FROM e2 a CROSS JOIN e2 b),
e8 AS (SELECT 1 AS x FROM e4 a CROSS JOIN e4 b),
e12 AS (SELECT 1 AS x FROM e8 a CROSS JOIN e4 b),
ds_sv AS (
    SELECT TOP (1200) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM e12
),
ho_vn AS (
    SELECT * FROM (VALUES
        (0, N'Nguyễn'), (1, N'Trần'), (2, N'Lê'), (3, N'Phạm'), (4, N'Hoàng'),
        (5, N'Huỳnh'), (6, N'Phan'), (7, N'Vũ'), (8, N'Võ'), (9, N'Đặng'),
        (10, N'Bùi'), (11, N'Đỗ'), (12, N'Hồ'), (13, N'Ngô'), (14, N'Dương'), (15, N'Lý')
    ) AS t(idx, ten_ho)
),
dem_vn AS (
    SELECT * FROM (VALUES
        (0, N'Minh'), (1, N'Ngọc'), (2, N'Thuỳ'), (3, N'Duy'), (4, N'Tiến'),
        (5, N'Gia'), (6, N'Quang'), (7, N'Phương'), (8, N'Anh'), (9, N'Đức')
    ) AS t(idx, ten_dem)
),
ten_vn AS (
    SELECT * FROM (VALUES
        (0, N'An'), (1, N'Bình'), (2, N'Châu'), (3, N'Dương'), (4, N'Hà'),
        (5, N'Huy'), (6, N'Khánh'), (7, N'Lan'), (8, N'Linh'), (9, N'Lộc'),
        (10, N'Mạnh'), (11, N'My'), (12, N'Ngân'), (13, N'Nhật'), (14, N'Phúc'), (15, N'Trang')
    ) AS t(idx, ten_rieng)
)
INSERT INTO dbo.tai_khoan (ten_dang_nhap, mat_khau_bam, email, ho_ten, so_dien_thoai, vai_tro, dang_hoat_dong)
SELECT
    CONCAT(N'sv', RIGHT(CONCAT(N'0000', s.n), 4)),
    N'SEED_PLACEHOLDER_HASH',
    CONCAT(N'sv', RIGHT(CONCAT(N'0000', s.n), 4), N'@sv.dt4.edu.vn'),
    CONCAT(h.ten_ho, N' ', d.ten_dem, N' ', t.ten_rieng),
    CONCAT(N'098', RIGHT(CONCAT(N'0000000', s.n), 7)),
    N'SINH_VIEN',
    1
FROM ds_sv s
INNER JOIN ho_vn h ON h.idx = (s.n - 1) % 16
INNER JOIN dem_vn d ON d.idx = ((s.n - 1) / 16) % 10
INNER JOIN ten_vn t ON t.idx = ((s.n - 1) / 7) % 16
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.tai_khoan tk
    WHERE tk.ten_dang_nhap = CONCAT(N'sv', RIGHT(CONCAT(N'0000', s.n), 4))
);
GO

;WITH ds_nganh AS (
    SELECT id, ma_nganh, ROW_NUMBER() OVER (ORDER BY id) AS rn FROM dbo.nganh_hoc
),
so_nganh AS (
    SELECT COUNT(*) AS tong FROM dbo.nganh_hoc
)
INSERT INTO dbo.sinh_vien (
    tai_khoan_id, ma_sinh_vien, nganh_hoc_id, lop_hanh_chinh,
    khoa_nhap_hoc, ngay_sinh, gioi_tinh, trang_thai_hoc_tap
)
SELECT
    tk.id,
    UPPER(tk.ten_dang_nhap),
    dn.id,
    CONCAT(N'75DC', RIGHT(dn.ma_nganh, 2), RIGHT(CONCAT(N'00', ((sv_num - 1) % 4) + 21), 2)),
    2022 + ((sv_num - 1) % 3),
    DATEADD(DAY, (sv_num * 17) % 900, CAST('2004-01-01' AS DATE)),
    CASE WHEN sv_num % 3 = 0 THEN N'NU' ELSE N'NAM' END,
    N'DANG_HOC'
FROM (
    SELECT tk.*, CAST(SUBSTRING(tk.ten_dang_nhap, 3, 10) AS INT) AS sv_num
    FROM dbo.tai_khoan tk
    WHERE tk.vai_tro = N'SINH_VIEN'
) tk
CROSS JOIN so_nganh sn
INNER JOIN ds_nganh dn ON dn.rn = ((tk.sv_num - 1) % sn.tong) + 1
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.sinh_vien sv WHERE sv.tai_khoan_id = tk.id
);
GO

-- Nap 240 lop hoc phan (40 hoc phan x 6 hoc ky); lop IT101 cua 2025_2026_HK2 co si_so_toi_da = 51 de san sang demo 1 cho trong
;WITH ds_hp AS (
    SELECT id, ma_hoc_phan, ROW_NUMBER() OVER (ORDER BY id) - 1 AS hp_idx FROM dbo.hoc_phan
),
ds_hk AS (
    SELECT id, ma_hoc_ky, dang_mo_dang_ky, ROW_NUMBER() OVER (ORDER BY nam_hoc_bat_dau, thu_tu_hoc_ky) - 1 AS hk_idx FROM dbo.hoc_ky
),
ds_gv AS (
    SELECT id, ROW_NUMBER() OVER (ORDER BY id) - 1 AS gv_idx FROM dbo.giang_vien
)
INSERT INTO dbo.lop_hoc_phan (ma_lop_hoc_phan, hoc_phan_id, hoc_ky_id, giang_vien_id, si_so_toi_da, trang_thai)
SELECT
    CONCAT(N'LHP_', hk.ma_hoc_ky, N'_', hp.ma_hoc_phan) AS ma_lop,
    hp.id,
    hk.id,
    gv.id,
    CASE
        WHEN hk.ma_hoc_ky = N'2025_2026_HK2' AND hp.ma_hoc_phan = N'IT101' THEN 51
        ELSE 70
    END AS si_so_toi_da,
    CASE WHEN hk.dang_mo_dang_ky = 1 THEN N'MO_DANG_KY' ELSE N'DA_KHOA' END AS trang_thai
FROM ds_hk hk
CROSS JOIN ds_hp hp
INNER JOIN ds_gv gv ON gv.gv_idx = (hp.hp_idx % 30)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.lop_hoc_phan lhp
    WHERE lhp.ma_lop_hoc_phan = CONCAT(N'LHP_', hk.ma_hoc_ky, N'_', hp.ma_hoc_phan)
);
GO

-- Nap lich hoc (thuc the yeu) cho 240 lop hoc phan theo luoi toan hoc khong trung phong, khong trung giang vien
;WITH ds_hp AS (
    SELECT id, ROW_NUMBER() OVER (ORDER BY id) - 1 AS hp_idx FROM dbo.hoc_phan
),
ds_phong AS (
    SELECT id, ROW_NUMBER() OVER (ORDER BY id) - 1 AS phong_idx FROM dbo.phong_hoc
)
INSERT INTO dbo.lich_hoc (
    lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id,
    thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc, tuan_bat_dau, tuan_ket_thuc
)
SELECT
    lhp.id,
    1 AS thu_tu_buoi,
    p.id,
    2 + ((hp.hp_idx % 20) / 4) AS thu_trong_tuan,
    ((hp.hp_idx % 20) % 4) * 3 + 1 AS tiet_bat_dau,
    ((hp.hp_idx % 20) % 4) * 3 + 3 AS tiet_ket_thuc,
    1 AS tuan_bat_dau,
    15 AS tuan_ket_thuc
FROM dbo.lop_hoc_phan lhp
INNER JOIN ds_hp hp ON hp.id = lhp.hoc_phan_id
INNER JOIN ds_phong p ON p.phong_idx = CASE
    WHEN hp.hp_idx < 20 THEN hp.hp_idx
    ELSE ((hp.hp_idx - 20 + 10) % 30)
END
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.lich_hoc lh
    WHERE lh.lop_hoc_phan_id = lhp.id AND lh.thu_tu_buoi = 1
);
GO

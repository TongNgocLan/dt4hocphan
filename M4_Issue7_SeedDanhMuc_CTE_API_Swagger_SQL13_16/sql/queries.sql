USE [dt4hocphan];
GO

-- Cau 01: Danh sach sinh vien kem thong tin tai khoan, nganh hoc va khoa quan ly (JOIN 4 bang)
SELECT TOP (20)
    sv.ma_sinh_vien,
    tk.ho_ten,
    sv.lop_hanh_chinh,
    sv.khoa_nhap_hoc,
    nh.ma_nganh,
    nh.ten_nganh,
    kh.ten_khoa
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
INNER JOIN dbo.khoa kh ON kh.id = nh.khoa_id
ORDER BY sv.ma_sinh_vien;
GO

-- Cau 02: Thoi khoa bieu hoc ky dang mo dang ky cua sinh vien SV0002 (JOIN 6 bang)
SELECT
    sv.ma_sinh_vien,
    hk.ma_hoc_ky,
    lhp.ma_lop_hoc_phan,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    lh.thu_trong_tuan,
    lh.tiet_bat_dau,
    lh.tiet_ket_thuc,
    ph.ma_phong,
    tk_gv.ho_ten AS giang_vien
FROM dbo.dang_ky_hoc_phan dk
INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.lich_hoc lh ON lh.lop_hoc_phan_id = lhp.id
INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
INNER JOIN dbo.giang_vien gv ON gv.id = lhp.giang_vien_id
INNER JOIN dbo.tai_khoan tk_gv ON tk_gv.id = gv.tai_khoan_id
WHERE sv.ma_sinh_vien = N'SV0002'
  AND hk.dang_mo_dang_ky = 1
  AND dk.trang_thai = N'DA_DANG_KY'
ORDER BY lh.thu_trong_tuan, lh.tiet_bat_dau;
GO

-- Cau 03: Bang diem chi tiet va quy doi diem chu cho cac luot da co diem cua sinh vien SV0002 (JOIN 6 bang)
SELECT
    hk.ma_hoc_ky,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    kq.diem_chuyen_can,
    kq.diem_giua_ky,
    kq.diem_cuoi_ky,
    dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky) AS diem_tong_ket,
    td.diem_chu,
    td.diem_he_4,
    td.dat_mon
FROM dbo.ket_qua_hoc_tap kq
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id
INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.thang_diem td
    ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
       BETWEEN td.diem_toi_thieu AND td.diem_toi_da
WHERE sv.ma_sinh_vien = N'SV0002'
  AND dk.trang_thai = N'DA_DANG_KY'
ORDER BY hk.nam_hoc_bat_dau, hk.thu_tu_hoc_ky, hp.ma_hoc_phan;
GO

-- Cau 04: Danh sach lop hoc phan dang mo dang ky kem giang vien, phong hoc va si so hien tai (JOIN 5 bang)
SELECT
    lhp.ma_lop_hoc_phan,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    tk_gv.ho_ten AS giang_vien,
    ph.ma_phong,
    lh.thu_trong_tuan,
    lh.tiet_bat_dau,
    lh.tiet_ket_thuc,
    lhp.si_so_toi_da
FROM dbo.lop_hoc_phan lhp
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.giang_vien gv ON gv.id = lhp.giang_vien_id
INNER JOIN dbo.tai_khoan tk_gv ON tk_gv.id = gv.tai_khoan_id
INNER JOIN dbo.lich_hoc lh ON lh.lop_hoc_phan_id = lhp.id
INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
WHERE hk.dang_mo_dang_ky = 1
  AND lhp.trang_thai = N'MO_DANG_KY'
ORDER BY hp.ma_hoc_phan;
GO

-- Cau 05: Tim cac hoc phan chua duoc mo lop trong hoc ky 2025_2026_HK2 (LEFT OUTER JOIN)
SELECT
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    kh.ten_khoa
FROM dbo.hoc_phan hp
INNER JOIN dbo.khoa kh ON kh.id = hp.khoa_id
LEFT JOIN dbo.lop_hoc_phan lhp
    ON lhp.hoc_phan_id = hp.id
   AND lhp.hoc_ky_id = (SELECT id FROM dbo.hoc_ky WHERE ma_hoc_ky = N'2025_2026_HK2')
WHERE lhp.id IS NULL
ORDER BY hp.ma_hoc_phan;
GO

-- Cau 06: Thong ke so lop giang day cua tat ca giang vien trong ky dang mo ke ca nguoi chua co lop (LEFT OUTER JOIN)
SELECT
    gv.ma_giang_vien,
    tk.ho_ten,
    kh.ten_khoa,
    COUNT(lhp.id) AS so_lop_giang_day
FROM dbo.giang_vien gv
INNER JOIN dbo.tai_khoan tk ON tk.id = gv.tai_khoan_id
INNER JOIN dbo.khoa kh ON kh.id = gv.khoa_id
LEFT JOIN dbo.lop_hoc_phan lhp
    ON lhp.giang_vien_id = gv.id
   AND lhp.hoc_ky_id IN (SELECT id FROM dbo.hoc_ky WHERE dang_mo_dang_ky = 1)
   AND lhp.trang_thai <> N'DA_HUY'
GROUP BY gv.ma_giang_vien, tk.ho_ten, kh.ten_khoa
ORDER BY so_lop_giang_day DESC, gv.ma_giang_vien;
GO

-- Cau 07: Liet ke cac phong hoc dang trong hoan toan (chua xep lich) trong hoc ky 2025_2026_HK2 (LEFT OUTER JOIN)
SELECT
    ph.ma_phong,
    ph.toa_nha,
    ph.suc_chua,
    ph.loai_phong
FROM dbo.phong_hoc ph
LEFT JOIN dbo.lich_hoc lh
    INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = lh.lop_hoc_phan_id
    INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id AND hk.ma_hoc_ky = N'2025_2026_HK2'
    ON lh.phong_hoc_id = ph.id
WHERE lh.id IS NULL
ORDER BY ph.ma_phong;
GO

-- Cau 08: Cac lop hoc phan o ky dang mo co ty le lap day >= 70% (GROUP BY + HAVING)
SELECT
    lhp.ma_lop_hoc_phan,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    lhp.si_so_toi_da,
    COUNT(dk.id) AS so_da_dang_ky,
    CAST(100.0 * COUNT(dk.id) / lhp.si_so_toi_da AS DECIMAL(5,2)) AS ty_le_lap_day
FROM dbo.lop_hoc_phan lhp
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
LEFT JOIN dbo.dang_ky_hoc_phan dk
    ON dk.lop_hoc_phan_id = lhp.id
   AND dk.trang_thai = N'DA_DANG_KY'
WHERE hk.dang_mo_dang_ky = 1
GROUP BY lhp.ma_lop_hoc_phan, hp.ma_hoc_phan, hp.ten_hoc_phan, lhp.si_so_toi_da
HAVING 100.0 * COUNT(dk.id) / lhp.si_so_toi_da >= 70.0
ORDER BY ty_le_lap_day DESC, lhp.ma_lop_hoc_phan;
GO

-- Cau 09: Nhung sinh vien dang ky tu 6 tin chi tro len trong hoc ky dang mo (GROUP BY + HAVING)
SELECT TOP (20)
    sv.ma_sinh_vien,
    tk.ho_ten,
    COUNT(dk.id) AS so_lop_da_dang_ky,
    SUM(hp.so_tin_chi) AS tong_tin_chi
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.sinh_vien_id = sv.id AND dk.trang_thai = N'DA_DANG_KY'
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id AND hk.dang_mo_dang_ky = 1
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
GROUP BY sv.ma_sinh_vien, tk.ho_ten
HAVING SUM(hp.so_tin_chi) >= 6
ORDER BY tong_tin_chi DESC, sv.ma_sinh_vien;
GO

-- Cau 10: Cac hoc phan co ty le khong dat mon > 5% tren tong luot da cham diem (GROUP BY + HAVING)
SELECT
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    COUNT(kq.id) AS tong_luot_cham_diem,
    SUM(CASE WHEN td.dat_mon = 0 THEN 1 ELSE 0 END) AS so_luot_rot,
    CAST(100.0 * SUM(CASE WHEN td.dat_mon = 0 THEN 1 ELSE 0 END) / COUNT(kq.id) AS DECIMAL(5,2)) AS ty_le_rot_phan_tram
FROM dbo.ket_qua_hoc_tap kq
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id AND dk.trang_thai = N'DA_DANG_KY'
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.thang_diem td
    ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
       BETWEEN td.diem_toi_thieu AND td.diem_toi_da
GROUP BY hp.ma_hoc_phan, hp.ten_hoc_phan
HAVING 100.0 * SUM(CASE WHEN td.dat_mon = 0 THEN 1 ELSE 0 END) / COUNT(kq.id) > 5.0
ORDER BY ty_le_rot_phan_tram DESC;
GO

-- Cau 11: Thong ke cac khoa co tong luot dang ky hop le > 500 va diem tong ket trung binh (GROUP BY + HAVING)
SELECT
    kh.ma_khoa,
    kh.ten_khoa,
    COUNT(dk.id) AS tong_luot_dang_ky,
    CAST(AVG(
        CASE
            WHEN kq.id IS NOT NULL
                THEN dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
        END
    ) AS DECIMAL(4,2)) AS diem_tb_toan_khoa
FROM dbo.khoa kh
INNER JOIN dbo.hoc_phan hp ON hp.khoa_id = kh.id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.hoc_phan_id = hp.id
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.lop_hoc_phan_id = lhp.id AND dk.trang_thai = N'DA_DANG_KY'
LEFT JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
GROUP BY kh.ma_khoa, kh.ten_khoa
HAVING COUNT(dk.id) > 500
ORDER BY tong_luot_dang_ky DESC;
GO

-- Cau 12: Sinh vien co diem trung binh tich luy he 10 cao hon muc trung binh cua chinh nganh minh (Correlated Subquery)
SELECT TOP (20)
    sv.ma_sinh_vien,
    tk.ho_ten,
    nh.ten_nganh,
    CAST(AVG(dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)) AS DECIMAL(4,2)) AS diem_tb_sv
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.sinh_vien_id = sv.id AND dk.trang_thai = N'DA_DANG_KY'
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
GROUP BY sv.id, sv.ma_sinh_vien, tk.ho_ten, sv.nganh_hoc_id, nh.ten_nganh
HAVING AVG(dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)) > (
    SELECT AVG(dbo.fn_tinh_diem_tong_ket(kq2.diem_chuyen_can, kq2.diem_giua_ky, kq2.diem_cuoi_ky))
    FROM dbo.sinh_vien sv2
    INNER JOIN dbo.dang_ky_hoc_phan dk2 ON dk2.sinh_vien_id = sv2.id AND dk2.trang_thai = N'DA_DANG_KY'
    INNER JOIN dbo.lop_hoc_phan lhp2 ON lhp2.id = dk2.lop_hoc_phan_id
    INNER JOIN dbo.hoc_phan hp2 ON hp2.id = lhp2.hoc_phan_id
    INNER JOIN dbo.ket_qua_hoc_tap kq2 ON kq2.dang_ky_id = dk2.id
    WHERE sv2.nganh_hoc_id = sv.nganh_hoc_id
)
ORDER BY diem_tb_sv DESC;
GO

-- Cau 13: Cac lop hoc phan co so sinh vien dang ky cao hon trung binh cac lop khac cua cung hoc phan (Correlated Subquery)
SELECT
    lhp.ma_lop_hoc_phan,
    hp.ma_hoc_phan,
    hk.ma_hoc_ky,
    (
        SELECT COUNT(*)
        FROM dbo.dang_ky_hoc_phan dk
        WHERE dk.lop_hoc_phan_id = lhp.id AND dk.trang_thai = N'DA_DANG_KY'
    ) AS si_so_dang_ky
FROM dbo.lop_hoc_phan lhp
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
WHERE (
    SELECT COUNT(*)
    FROM dbo.dang_ky_hoc_phan dk
    WHERE dk.lop_hoc_phan_id = lhp.id AND dk.trang_thai = N'DA_DANG_KY'
) > (
    SELECT AVG(CAST(dem.cnt AS FLOAT))
    FROM (
        SELECT COUNT(dk2.id) AS cnt
        FROM dbo.lop_hoc_phan lhp2
        LEFT JOIN dbo.dang_ky_hoc_phan dk2
            ON dk2.lop_hoc_phan_id = lhp2.id AND dk2.trang_thai = N'DA_DANG_KY'
        WHERE lhp2.hoc_phan_id = lhp.hoc_phan_id
        GROUP BY lhp2.id
    ) dem
)
ORDER BY hp.ma_hoc_phan, hk.ma_hoc_ky;
GO

-- Cau 14: Hoc phan co so tin chi lon hon trung binh so tin chi cua khoa quan ly (Correlated Subquery)
SELECT
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    kh.ten_khoa,
    hp.so_tin_chi
FROM dbo.hoc_phan hp
INNER JOIN dbo.khoa kh ON kh.id = hp.khoa_id
WHERE hp.so_tin_chi > (
    SELECT AVG(CAST(hp2.so_tin_chi AS FLOAT))
    FROM dbo.hoc_phan hp2
    WHERE hp2.khoa_id = hp.khoa_id
)
ORDER BY kh.ma_khoa, hp.so_tin_chi DESC;
GO

-- Cau 15: Liet ke day du chuoi mon tien quyet nhieu bac cua hoc phan IT499 (Recursive CTE)
;WITH chuoi_tien_quyet AS (
    SELECT
        1 AS cap_do,
        tq.hoc_phan_id,
        tq.hoc_phan_tien_quyet_id,
        tq.loai_rang_buoc,
        tq.diem_toi_thieu_dat,
        CAST(CONCAT(hp_goc.ma_hoc_phan, N' -> ', hp_tq.ma_hoc_phan) AS NVARCHAR(1000)) AS duong_dan,
        CAST(CONCAT(N'|', hp_goc.id, N'|', hp_tq.id, N'|') AS NVARCHAR(1000)) AS dau_vet
    FROM dbo.tien_quyet tq
    INNER JOIN dbo.hoc_phan hp_goc ON hp_goc.id = tq.hoc_phan_id
    INNER JOIN dbo.hoc_phan hp_tq ON hp_tq.id = tq.hoc_phan_tien_quyet_id
    WHERE hp_goc.ma_hoc_phan = N'IT499'

    UNION ALL

    SELECT
        c.cap_do + 1,
        tq.hoc_phan_id,
        tq.hoc_phan_tien_quyet_id,
        tq.loai_rang_buoc,
        tq.diem_toi_thieu_dat,
        CAST(CONCAT(c.duong_dan, N' -> ', hp_tq.ma_hoc_phan) AS NVARCHAR(1000)),
        CAST(CONCAT(c.dau_vet, hp_tq.id, N'|') AS NVARCHAR(1000))
    FROM chuoi_tien_quyet c
    INNER JOIN dbo.tien_quyet tq ON tq.hoc_phan_id = c.hoc_phan_tien_quyet_id
    INNER JOIN dbo.hoc_phan hp_tq ON hp_tq.id = tq.hoc_phan_tien_quyet_id
    WHERE c.cap_do < 10
      AND CHARINDEX(CONCAT(N'|', hp_tq.id, N'|'), c.dau_vet) = 0
)
SELECT
    c.cap_do,
    hp.ma_hoc_phan AS ma_mon_tien_quyet,
    hp.ten_hoc_phan,
    c.loai_rang_buoc,
    c.diem_toi_thieu_dat,
    c.duong_dan
FROM chuoi_tien_quyet c
INNER JOIN dbo.hoc_phan hp ON hp.id = c.hoc_phan_tien_quyet_id
ORDER BY c.cap_do, c.duong_dan;
GO

-- Cau 16: Tim tat ca cac hoc phan co chuoi tien quyet sau tu 3 bac tro len (Recursive CTE)
;WITH do_sau_tq AS (
    SELECT
        hp_goc.id AS hoc_phan_goc_id,
        hp_goc.ma_hoc_phan AS ma_hoc_phan_goc,
        tq.hoc_phan_tien_quyet_id,
        1 AS do_sau,
        CAST(CONCAT(hp_goc.ma_hoc_phan, N' -> ', hp_tq.ma_hoc_phan) AS NVARCHAR(1000)) AS chuoi_mon,
        CAST(CONCAT(N'|', hp_goc.id, N'|', hp_tq.id, N'|') AS NVARCHAR(1000)) AS dau_vet
    FROM dbo.tien_quyet tq
    INNER JOIN dbo.hoc_phan hp_goc ON hp_goc.id = tq.hoc_phan_id
    INNER JOIN dbo.hoc_phan hp_tq ON hp_tq.id = tq.hoc_phan_tien_quyet_id

    UNION ALL

    SELECT
        d.hoc_phan_goc_id,
        d.ma_hoc_phan_goc,
        tq.hoc_phan_tien_quyet_id,
        d.do_sau + 1,
        CAST(CONCAT(d.chuoi_mon, N' -> ', hp_tq.ma_hoc_phan) AS NVARCHAR(1000)),
        CAST(CONCAT(d.dau_vet, hp_tq.id, N'|') AS NVARCHAR(1000))
    FROM do_sau_tq d
    INNER JOIN dbo.tien_quyet tq ON tq.hoc_phan_id = d.hoc_phan_tien_quyet_id
    INNER JOIN dbo.hoc_phan hp_tq ON hp_tq.id = tq.hoc_phan_tien_quyet_id
    WHERE d.do_sau < 10
      AND CHARINDEX(CONCAT(N'|', hp_tq.id, N'|'), d.dau_vet) = 0
)
SELECT
    ma_hoc_phan_goc,
    MAX(do_sau) AS do_sau_toi_da,
    MAX(chuoi_mon) AS chuoi_dai_nhat_minh_hoa
FROM do_sau_tq
GROUP BY hoc_phan_goc_id, ma_hoc_phan_goc
HAVING MAX(do_sau) >= 3
ORDER BY do_sau_toi_da DESC, ma_hoc_phan_goc;
GO

-- Cau 17: Tinh GPA tich luy he 4 va xep hang sinh vien trong tung nganh hoc (Window Function RANK, DENSE_RANK)
;WITH diem_sv AS (
    SELECT
        sv.id AS sinh_vien_id,
        sv.ma_sinh_vien,
        tk.ho_ten,
        nh.ma_nganh,
        nh.ten_nganh,
        dbo.fn_tinh_gpa_tich_luy(sv.id) AS gpa_tich_luy
    FROM dbo.sinh_vien sv
    INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
    INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
    WHERE EXISTS (
        SELECT 1
        FROM dbo.dang_ky_hoc_phan dk
        INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
        WHERE dk.sinh_vien_id = sv.id AND dk.trang_thai = N'DA_DANG_KY'
    )
)
SELECT TOP (30)
    ma_nganh,
    ma_sinh_vien,
    ho_ten,
    gpa_tich_luy,
    RANK() OVER (PARTITION BY ma_nganh ORDER BY gpa_tich_luy DESC) AS thu_hang_rank,
    DENSE_RANK() OVER (PARTITION BY ma_nganh ORDER BY gpa_tich_luy DESC) AS thu_hang_dense
FROM diem_sv
ORDER BY ma_nganh, thu_hang_rank, ma_sinh_vien;
GO

-- Cau 18: Top 3 sinh vien co diem TB cao nhat moi khoa va so sanh voi diem TB toan khoa (ROW_NUMBER + AVG() OVER)
;WITH thong_ke_sv AS (
    SELECT
        kh.id AS khoa_id,
        kh.ma_khoa,
        kh.ten_khoa,
        sv.ma_sinh_vien,
        tk.ho_ten,
        CAST(AVG(dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)) AS DECIMAL(4,2)) AS diem_tb_sv
    FROM dbo.sinh_vien sv
    INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
    INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
    INNER JOIN dbo.khoa kh ON kh.id = nh.khoa_id
    INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.sinh_vien_id = sv.id AND dk.trang_thai = N'DA_DANG_KY'
    INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
    INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
    INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
    GROUP BY kh.id, kh.ma_khoa, kh.ten_khoa, sv.id, sv.ma_sinh_vien, tk.ho_ten
),
xep_hang_khoa AS (
    SELECT
        ma_khoa,
        ten_khoa,
        ma_sinh_vien,
        ho_ten,
        diem_tb_sv,
        CAST(AVG(diem_tb_sv) OVER (PARTITION BY khoa_id) AS DECIMAL(4,2)) AS diem_tb_khoa,
        ROW_NUMBER() OVER (PARTITION BY khoa_id ORDER BY diem_tb_sv DESC, ma_sinh_vien) AS stt_trong_khoa
    FROM thong_ke_sv
)
SELECT
    ma_khoa,
    ten_khoa,
    stt_trong_khoa,
    ma_sinh_vien,
    ho_ten,
    diem_tb_sv,
    diem_tb_khoa,
    CAST(diem_tb_sv - diem_tb_khoa AS DECIMAL(4,2)) AS chenh_lech_so_voi_khoa
FROM xep_hang_khoa
WHERE stt_trong_khoa <= 3
ORDER BY ma_khoa, stt_trong_khoa;
GO

-- Cau 19: Tinh tin chi tich luy cong don theo tung hoc ky cua sinh vien SV0002 (SUM() OVER)
;WITH tin_chi_ky AS (
    SELECT
        hk.nam_hoc_bat_dau,
        hk.thu_tu_hoc_ky,
        hk.ma_hoc_ky,
        SUM(CASE WHEN td.dat_mon = 1 THEN hp.so_tin_chi ELSE 0 END) AS tin_chi_dat_trong_ky
    FROM dbo.dang_ky_hoc_phan dk
    INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
    INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
    INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
    INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
    INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
    INNER JOIN dbo.thang_diem td
        ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
           BETWEEN td.diem_toi_thieu AND td.diem_toi_da
    WHERE sv.ma_sinh_vien = N'SV0002'
      AND dk.trang_thai = N'DA_DANG_KY'
    GROUP BY hk.nam_hoc_bat_dau, hk.thu_tu_hoc_ky, hk.ma_hoc_ky
)
SELECT
    ma_hoc_ky,
    tin_chi_dat_trong_ky,
    SUM(tin_chi_dat_trong_ky) OVER (
        ORDER BY nam_hoc_bat_dau, thu_tu_hoc_ky
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS tin_chi_tich_luy_cong_don
FROM tin_chi_ky
ORDER BY nam_hoc_bat_dau, thu_tu_hoc_ky;
GO

-- Cau 20: Phep chia quan he - Tim sinh vien da hoc DAT TAT CA cac hoc phan tien quyet truc tiep cua IT303 (NOT EXISTS kep)
SELECT TOP (20)
    sv.ma_sinh_vien,
    tk.ho_ten,
    sv.lop_hanh_chinh
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
WHERE sv.trang_thai_hoc_tap = N'DANG_HOC'
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.tien_quyet tq
      INNER JOIN dbo.hoc_phan hp_dich ON hp_dich.id = tq.hoc_phan_id
      WHERE hp_dich.ma_hoc_phan = N'IT303'
        AND tq.loai_rang_buoc = N'TIEN_QUYET'
        AND NOT EXISTS (
            SELECT 1
            FROM dbo.dang_ky_hoc_phan dk
            INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
            INNER JOIN dbo.hoc_phan hp_tq ON hp_tq.id = lhp.hoc_phan_id
            INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
            WHERE dk.sinh_vien_id = sv.id
              AND dk.trang_thai = N'DA_DANG_KY'
              AND hp_tq.id = tq.hoc_phan_tien_quyet_id
              AND dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                  >= tq.diem_toi_thieu_dat
        )
  )
ORDER BY sv.ma_sinh_vien;
GO

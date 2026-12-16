USE [dt4hocphan];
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

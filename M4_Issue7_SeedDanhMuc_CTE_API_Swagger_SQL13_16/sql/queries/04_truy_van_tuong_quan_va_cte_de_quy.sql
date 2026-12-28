USE [dt4hocphan];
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

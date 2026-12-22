USE [dt4hocphan];
GO

-- Nap 12.000 dong dang_ky_hoc_phan (>= 10.000 dong) theo phan hoach nhom bao dam khong trung lich sinh vien
-- Moi nhom 50 sinh vien (g = 0..23) dang ky 10 lop theo cong thuc c = k * 24 + g
;WITH ds_sv AS (
    SELECT id, (ROW_NUMBER() OVER (ORDER BY id) - 1) AS sv_idx
    FROM dbo.sinh_vien
),
ds_lop AS (
    SELECT
        lhp.id,
        lhp.ma_lop_hoc_phan,
        hk.dang_mo_dang_ky,
        (ROW_NUMBER() OVER (ORDER BY hk.nam_hoc_bat_dau, hk.thu_tu_hoc_ky, lhp.hoc_phan_id) - 1) AS lop_idx
    FROM dbo.lop_hoc_phan lhp
    INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
),
ds_k AS (
    SELECT k FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS t(k)
),
ghep_cap AS (
    SELECT
        sv.id AS sinh_vien_id,
        sv.sv_idx,
        l.id AS lop_hoc_phan_id,
        l.lop_idx,
        l.ma_lop_hoc_phan,
        l.dang_mo_dang_ky
    FROM ds_sv sv
    CROSS JOIN ds_k dk
    INNER JOIN ds_lop l ON l.lop_idx = dk.k * 24 + (sv.sv_idx / 50)
)
INSERT INTO dbo.dang_ky_hoc_phan (
    sinh_vien_id, lop_hoc_phan_id, thoi_gian_dang_ky, trang_thai, thoi_gian_huy, ly_do_huy
)
SELECT
    gc.sinh_vien_id,
    gc.lop_hoc_phan_id,
    DATEADD(MINUTE, (gc.sv_idx + gc.lop_idx) % 500, CAST('2025-09-01T08:00:00' AS DATETIME2)),
    CASE
        -- Giu nguyen 50 sinh vien dang ky hop le tai lop LHP_2025_2026_HK2_IT101 de chi con dung 1 cho trong
        WHEN gc.ma_lop_hoc_phan <> N'LHP_2025_2026_HK2_IT101'
             AND (gc.sv_idx + gc.lop_idx) % 12 = 0 THEN N'DA_HUY'
        ELSE N'DA_DANG_KY'
    END,
    CASE
        WHEN gc.ma_lop_hoc_phan <> N'LHP_2025_2026_HK2_IT101'
             AND (gc.sv_idx + gc.lop_idx) % 12 = 0
            THEN DATEADD(MINUTE, (gc.sv_idx + gc.lop_idx) % 500 + 45, CAST('2025-09-01T08:00:00' AS DATETIME2))
        ELSE NULL
    END,
    CASE
        WHEN gc.ma_lop_hoc_phan <> N'LHP_2025_2026_HK2_IT101'
             AND (gc.sv_idx + gc.lop_idx) % 12 = 0
            THEN N'Sinh viên tự điều chỉnh kế hoạch học tập'
        ELSE NULL
    END
FROM ghep_cap gc
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.dang_ky_hoc_phan dk
    WHERE dk.sinh_vien_id = gc.sinh_vien_id
      AND dk.lop_hoc_phan_id = gc.lop_hoc_phan_id
);
GO

-- Nap ket qua hoc tap cho cac luot dang ky hop le thuoc 5 hoc ky da ket thuc
DECLARE @nguoi_nhap_id BIGINT = (
    SELECT TOP 1 id FROM dbo.tai_khoan WHERE ten_dang_nhap = N'daotao01'
);

INSERT INTO dbo.ket_qua_hoc_tap (
    dang_ky_id, diem_chuyen_can, diem_giua_ky, diem_cuoi_ky, nguoi_nhap_id, ngay_cap_nhat, trang_thai_duyet, nguoi_duyet_id, ngay_duyet, ghi_chu
)
SELECT
    dk.id,
    CAST(6.50 + ((dk.id * 5) % 35) * 0.10 AS DECIMAL(4,2)),
    CAST(5.00 + ((dk.id * 7) % 49) * 0.10 AS DECIMAL(4,2)),
    CASE
        WHEN dk.id % 10 = 0 THEN CAST(2.00 + (dk.id % 15) * 0.10 AS DECIMAL(4,2))
        ELSE CAST(4.50 + ((dk.id * 11) % 54) * 0.10 AS DECIMAL(4,2))
    END,
    @nguoi_nhap_id,
    DATEADD(HOUR, dk.id % 72, CAST('2025-06-20T09:00:00' AS DATETIME2)),
    N'DA_DUYET',
    @nguoi_nhap_id,
    DATEADD(HOUR, (dk.id % 72) + 2, CAST('2025-06-20T09:00:00' AS DATETIME2)),
    CASE WHEN dk.id % 10 = 0 THEN N'Chưa đạt điểm tối thiểu' ELSE N'Đã xác nhận bảng điểm' END
FROM dbo.dang_ky_hoc_phan dk
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
WHERE dk.trang_thai = N'DA_DANG_KY'
  AND hk.dang_mo_dang_ky = 0
  AND NOT EXISTS (
      SELECT 1 FROM dbo.ket_qua_hoc_tap kq WHERE kq.dang_ky_id = dk.id
  );
GO

-- Nap 105.000 dong vao nhat_ky_kiem_toan (>= 100.000 dong) phuc vu do hieu nang chi muc
-- Dung dai dia chi IP 10.7.* de kiem soat tinh idempotent khi chay lai script
DECLARE @so_dong_muc_tieu INT = 105000;
DECLARE @so_dong_hien_co INT = (
    SELECT COUNT(*) FROM dbo.nhat_ky_kiem_toan WHERE dia_chi_ip LIKE N'10.7.%'
);

IF @so_dong_hien_co < @so_dong_muc_tieu
BEGIN
    DECLARE @max_tk BIGINT = (SELECT MAX(id) FROM dbo.tai_khoan);
    DECLARE @min_tk BIGINT = (SELECT MIN(id) FROM dbo.tai_khoan);
    DECLARE @range_tk BIGINT = CASE WHEN @max_tk >= @min_tk THEN (@max_tk - @min_tk + 1) ELSE 1 END;

    ;WITH e1 AS (SELECT 1 AS x UNION ALL SELECT 1),
    e2 AS (SELECT 1 AS x FROM e1 a CROSS JOIN e1 b),
    e4 AS (SELECT 1 AS x FROM e2 a CROSS JOIN e2 b),
    e8 AS (SELECT 1 AS x FROM e4 a CROSS JOIN e4 b),
    e16 AS (SELECT 1 AS x FROM e8 a CROSS JOIN e8 b),
    e17 AS (SELECT 1 AS x FROM e16 a CROSS JOIN e1 b),
    tally AS (
        SELECT TOP (@so_dong_muc_tieu)
            ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS rn
        FROM e17
    )
    INSERT INTO dbo.nhat_ky_kiem_toan (
        tai_khoan_id, bang_tac_dong, ban_ghi_id, loai_hanh_dong,
        trang_thai, du_lieu_cu, du_lieu_moi, dia_chi_ip, thoi_gian_thuc_hien
    )
    SELECT
        @min_tk + (t.rn % @range_tk),
        CASE t.rn % 5
            WHEN 0 THEN N'dang_ky_hoc_phan'
            WHEN 1 THEN N'ket_qua_hoc_tap'
            WHEN 2 THEN N'lop_hoc_phan'
            WHEN 3 THEN N'tai_khoan'
            ELSE N'lich_hoc'
        END,
        (t.rn % 12000) + 1,
        CASE t.rn % 7
            WHEN 0 THEN N'DANG_KY'
            WHEN 1 THEN N'HUY_DANG_KY'
            WHEN 2 THEN N'NHAP_DIEM'
            WHEN 3 THEN N'DANG_NHAP'
            WHEN 4 THEN N'THEM'
            WHEN 5 THEN N'SUA'
            ELSE N'XOA'
        END,
        CASE WHEN t.rn % 10 = 0 THEN N'THAT_BAI' ELSE N'THANH_CONG' END,
        NULL,
        CONCAT(N'{"su_kien_thu":', t.rn, N'}'),
        CONCAT(N'10.7.', (t.rn / 250) % 250, N'.', (t.rn % 250) + 1),
        DATEADD(SECOND, t.rn, CAST('2025-01-01T00:00:00' AS DATETIME2))
    FROM tally t
    WHERE t.rn > @so_dong_hien_co;
END
GO

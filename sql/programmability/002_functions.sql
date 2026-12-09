USE [dt4hocphan];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Ham tinh diem tong ket he 10 theo cong thuc: Chuyen can * 0.2 + Giua ky * 0.3 + Cuoi ky * 0.5
CREATE OR ALTER FUNCTION dbo.fn_tinh_diem_tong_ket (
    @diem_chuyen_can DECIMAL(4,2),
    @diem_giua_ky DECIMAL(4,2),
    @diem_cuoi_ky DECIMAL(4,2)
)
RETURNS DECIMAL(4,2)
AS
BEGIN
    RETURN CAST(
        ROUND(
            @diem_chuyen_can * 0.20
            + @diem_giua_ky * 0.30
            + @diem_cuoi_ky * 0.50,
            2
        ) AS DECIMAL(4,2)
    );
END;
GO

-- Ham tinh GPA tich luy he 4 theo tin chi (moi hoc phan lay diem he 4 cao nhat da dat/hoc)
CREATE OR ALTER FUNCTION dbo.fn_tinh_gpa_tich_luy (
    @sinh_vien_id BIGINT
)
RETURNS DECIMAL(3,2)
AS
BEGIN
    DECLARE @gpa DECIMAL(3,2);

    ;WITH diem_theo_mon AS (
        SELECT
            hp.id AS hoc_phan_id,
            hp.so_tin_chi,
            MAX(td.diem_he_4) AS diem_he_4_cao_nhat
        FROM dbo.ket_qua_hoc_tap kq
        INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id
        INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
        INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
        INNER JOIN dbo.thang_diem td
            ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
               BETWEEN td.diem_toi_thieu AND td.diem_toi_da
        WHERE dk.sinh_vien_id = @sinh_vien_id
          AND dk.trang_thai = N'DA_DANG_KY'
          AND kq.trang_thai_duyet = N'DA_DUYET'
        GROUP BY hp.id, hp.so_tin_chi
    )
    SELECT @gpa = CAST(
        COALESCE(
            ROUND(
                SUM(diem_he_4_cao_nhat * CAST(so_tin_chi AS DECIMAL(10,2)))
                / NULLIF(SUM(CAST(so_tin_chi AS DECIMAL(10,2))), 0),
                2
            ),
            0.00
        ) AS DECIMAL(3,2)
    )
    FROM diem_theo_mon;

    RETURN ISNULL(@gpa, 0.00);
END;
GO

-- Ham tra ve chuoi hoc phan tien quyet nhieu bac bang Recursive CTE kem chong vong lap
CREATE OR ALTER FUNCTION dbo.fn_lay_chuoi_tien_quyet (
    @hoc_phan_id BIGINT
)
RETURNS TABLE
AS
RETURN (
    WITH chuoi_tien_quyet AS (
        SELECT
            1 AS cap_do,
            tq.hoc_phan_id AS hoc_phan_cha_id,
            hp_cha.ma_hoc_phan AS ma_hoc_phan_cha,
            tq.hoc_phan_tien_quyet_id,
            hp_tq.ma_hoc_phan,
            hp_tq.ten_hoc_phan,
            hp_tq.so_tin_chi,
            tq.loai_rang_buoc,
            tq.diem_toi_thieu_dat,
            CAST(CONCAT(hp_cha.ma_hoc_phan, N' -> ', hp_tq.ma_hoc_phan) AS NVARCHAR(1000)) AS duong_dan,
            CAST(CONCAT(N'|', hp_cha.id, N'|', hp_tq.id, N'|') AS NVARCHAR(1000)) AS dau_vet_id
        FROM dbo.tien_quyet tq
        INNER JOIN dbo.hoc_phan hp_cha ON hp_cha.id = tq.hoc_phan_id
        INNER JOIN dbo.hoc_phan hp_tq ON hp_tq.id = tq.hoc_phan_tien_quyet_id
        WHERE tq.hoc_phan_id = @hoc_phan_id

        UNION ALL

        SELECT
            c.cap_do + 1,
            tq.hoc_phan_id,
            hp_cha.ma_hoc_phan,
            tq.hoc_phan_tien_quyet_id,
            hp_tq.ma_hoc_phan,
            hp_tq.ten_hoc_phan,
            hp_tq.so_tin_chi,
            tq.loai_rang_buoc,
            tq.diem_toi_thieu_dat,
            CAST(CONCAT(c.duong_dan, N' -> ', hp_tq.ma_hoc_phan) AS NVARCHAR(1000)),
            CAST(CONCAT(c.dau_vet_id, hp_tq.id, N'|') AS NVARCHAR(1000))
        FROM chuoi_tien_quyet c
        INNER JOIN dbo.tien_quyet tq ON tq.hoc_phan_id = c.hoc_phan_tien_quyet_id
        INNER JOIN dbo.hoc_phan hp_cha ON hp_cha.id = tq.hoc_phan_id
        INNER JOIN dbo.hoc_phan hp_tq ON hp_tq.id = tq.hoc_phan_tien_quyet_id
        WHERE c.cap_do < 10
          AND CHARINDEX(CONCAT(N'|', hp_tq.id, N'|'), c.dau_vet_id) = 0
    )
    SELECT
        cap_do,
        hoc_phan_cha_id,
        ma_hoc_phan_cha,
        hoc_phan_tien_quyet_id,
        ma_hoc_phan,
        ten_hoc_phan,
        so_tin_chi,
        loai_rang_buoc,
        diem_toi_thieu_dat,
        duong_dan
    FROM chuoi_tien_quyet
);
GO

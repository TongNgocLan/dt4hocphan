USE [dt4hocphan];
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

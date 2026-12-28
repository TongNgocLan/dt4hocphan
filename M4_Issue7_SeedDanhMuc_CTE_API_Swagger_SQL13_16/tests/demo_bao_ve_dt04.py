import os
import pyodbc
from kiem_thu_dong_thoi_50_sv import chay_kiem_thu_dong_thoi_50_sv, tao_chuoi_ket_noi_pyodbc


def chay_demo_cte_de_quy_tien_quyet(ma_hoc_phan: str = "IT499") -> dict:
    conn = pyodbc.connect(tao_chuoi_ket_noi_pyodbc(), autocommit=True, timeout=30)
    try:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT id, ma_hoc_phan, ten_hoc_phan, so_tin_chi
            FROM dbo.hoc_phan
            WHERE ma_hoc_phan = ?
            """,
            [ma_hoc_phan],
        )
        hp = cur.fetchone()
        assert hp is not None, f"Khong tim thay hoc phan {ma_hoc_phan}"

        cur.execute(
            """
            SELECT
                cap_do,
                ma_hoc_phan_cha,
                ma_hoc_phan,
                ten_hoc_phan,
                loai_rang_buoc,
                diem_toi_thieu_dat,
                duong_dan
            FROM dbo.fn_lay_chuoi_tien_quyet(?)
            ORDER BY cap_do, duong_dan
            """,
            [hp[0]],
        )
        ds_nut = cur.fetchall()

        cur.execute(
            """
            ;WITH do_sau_tq AS (
                SELECT
                    hp_goc.id AS hoc_phan_goc_id,
                    hp_goc.ma_hoc_phan AS ma_hoc_phan_goc,
                    tq.hoc_phan_tien_quyet_id,
                    1 AS do_sau,
                    CAST(CONCAT(N'|', hp_goc.id, N'|', tq.hoc_phan_tien_quyet_id, N'|') AS NVARCHAR(1000)) AS dau_vet
                FROM dbo.tien_quyet tq
                INNER JOIN dbo.hoc_phan hp_goc ON hp_goc.id = tq.hoc_phan_id
                UNION ALL
                SELECT
                    d.hoc_phan_goc_id,
                    d.ma_hoc_phan_goc,
                    tq.hoc_phan_tien_quyet_id,
                    d.do_sau + 1,
                    CAST(CONCAT(d.dau_vet, tq.hoc_phan_tien_quyet_id, N'|') AS NVARCHAR(1000))
                FROM do_sau_tq d
                INNER JOIN dbo.tien_quyet tq ON tq.hoc_phan_id = d.hoc_phan_tien_quyet_id
                WHERE d.do_sau < 10
                  AND CHARINDEX(CONCAT(N'|', tq.hoc_phan_tien_quyet_id, N'|'), d.dau_vet) = 0
            )
            SELECT ma_hoc_phan_goc, MAX(do_sau) AS do_sau_toi_da
            FROM do_sau_tq
            GROUP BY hoc_phan_goc_id, ma_hoc_phan_goc
            HAVING MAX(do_sau) >= 3
            ORDER BY do_sau_toi_da DESC, ma_hoc_phan_goc
            """
        )
        ds_sau = cur.fetchall()

        return {
            "hoc_phan": f"{hp[1]} - {hp[2]} ({hp[3]} TC)",
            "tong_nhanh": len(ds_nut),
            "do_sau_toi_da": max((r[0] for r in ds_nut), default=0),
            "ds_nut": ds_nut,
            "mon_sau_tu_3_bac": ds_sau,
        }
    finally:
        conn.close()


if __name__ == "__main__":
    print("==================================================================")
    print("KICH BAN BAO VE 1: LOP CON 1 CHO, 50 SINH VIEN DANG KY CUNG LUC")
    print("==================================================================")
    kq_dong_thoi = chay_kiem_thu_dong_thoi_50_sv()
    print(f"Tong luong dong thoi      : {kq_dong_thoi['tong_luong']}")
    print(f"So dang ky thanh cong     : {kq_dong_thoi['so_thanh_cong']} ({kq_dong_thoi['sinh_vien_trung']})")
    print(f"So bi chan het cho (50007): {kq_dong_thoi['so_bi_chan_het_cho']}")
    print(f"So loi khac / deadlock    : {kq_dong_thoi['so_loi_khac']}")
    print(f"So dong thuc te trong DB  : {kq_dong_thoi['so_dong_thuc_te']}")
    assert kq_dong_thoi["so_thanh_cong"] == 1
    assert kq_dong_thoi["so_bi_chan_het_cho"] == 49
    assert kq_dong_thoi["so_loi_khac"] == 0
    assert kq_dong_thoi["so_dong_thuc_te"] == 1

    print()
    print("==================================================================")
    print("KICH BAN BAO VE 2: CTE DE QUY LIET KE CHUOI TIEN QUYET (IT499)")
    print("==================================================================")
    kq_cte = chay_demo_cte_de_quy_tien_quyet("IT499")
    print(f"Hoc phan muc tieu : {kq_cte['hoc_phan']}")
    print(f"Do sau de quy     : {kq_cte['do_sau_toi_da']} bac ({kq_cte['tong_nhanh']} nhanh)")
    for nut in kq_cte["ds_nut"]:
        print(f"  Bac {nut[0]} | {nut[1]} -> {nut[2]} ({nut[3]}) | {nut[4]} | {nut[6]}")
    print(f"Cac hoc phan co chuoi tien quyet >= 3 bac ({len(kq_cte['mon_sau_tu_3_bac'])} mon):")
    for m in kq_cte["mon_sau_tu_3_bac"]:
        print(f"  - {m[0]}: {m[1]} bac")
    assert kq_cte["do_sau_toi_da"] >= 5 and kq_cte["tong_nhanh"] >= 10

    print()
    print("KET LUAN CHUNG: CA 2 KICH BAN BAO VE DT04 PASS 100%")

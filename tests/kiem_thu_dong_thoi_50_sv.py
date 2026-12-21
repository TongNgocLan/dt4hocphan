from concurrent.futures import ThreadPoolExecutor
import os
import threading
import pyodbc


def tao_chuoi_ket_noi_pyodbc() -> str:
    host = os.environ.get("DB_HOST", "sqlserver")
    port = os.environ.get("DB_PORT", "1433")
    db = os.environ.get("DB_NAME", "dt4hocphan")
    user = os.environ.get("DB_USER", "dt4_app_user")
    password = os.environ.get("DB_PASSWORD", "")
    driver = os.environ.get("DB_ODBC_DRIVER", "ODBC Driver 18 for SQL Server")
    trust = os.environ.get("DB_TRUST_SERVER_CERTIFICATE", "yes")
    return (
        f"DRIVER={{{driver}}};"
        f"SERVER={host},{port};"
        f"DATABASE={db};"
        f"UID={user};"
        f"PWD={password};"
        f"Encrypt=yes;TrustServerCertificate={trust};"
    )


def chay_kiem_thu_dong_thoi_50_sv() -> dict:
    chuoi_ket_noi = tao_chuoi_ket_noi_pyodbc()
    ma_lop_tam = "LHP_TEST_50SV_1CHO"
    lop_tam_id = None

    ket_noi_chinh = pyodbc.connect(chuoi_ket_noi, autocommit=True, timeout=30)
    try:
        cur = ket_noi_chinh.cursor()

        # Don sach lop tam neu con sot lai tu lan chay truoc
        cur.execute(
            """
            DELETE dk
            FROM dbo.dang_ky_hoc_phan dk
            INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
            WHERE lhp.ma_lop_hoc_phan = ?
            """,
            [ma_lop_tam],
        )
        cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE ma_lop_hoc_phan = ?", [ma_lop_tam])

        # Tao lop tam chi co 1 cho trong vao Chu nhat tiet 10-12 de khong trung lich 50 sinh vien
        cur.execute(
            """
            INSERT INTO dbo.lop_hoc_phan (ma_lop_hoc_phan, hoc_phan_id, hoc_ky_id, giang_vien_id, si_so_toi_da, trang_thai)
            SELECT
                ?,
                (SELECT id FROM dbo.hoc_phan WHERE ma_hoc_phan = N'IT101'),
                (SELECT id FROM dbo.hoc_ky WHERE ma_hoc_ky = N'2025_2026_HK2'),
                (SELECT id FROM dbo.giang_vien WHERE ma_giang_vien = N'GV030'),
                1,
                N'MO_DANG_KY'
            """,
            [ma_lop_tam],
        )
        cur.execute("SELECT id FROM dbo.lop_hoc_phan WHERE ma_lop_hoc_phan = ?", [ma_lop_tam])
        lop_tam_id = cur.fetchone()[0]

        cur.execute(
            """
            INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc, tuan_bat_dau, tuan_ket_thuc)
            SELECT ?, 1, (SELECT id FROM dbo.phong_hoc WHERE ma_phong = N'C310'), 8, 10, 12, 1, 15
            """,
            [lop_tam_id],
        )

        # Lay 50 sinh vien dau tien dang hoc va chua tung hoc IT101
        cur.execute(
            """
            SELECT TOP (50) sv.id, sv.ma_sinh_vien
            FROM dbo.sinh_vien sv
            WHERE sv.trang_thai_hoc_tap = N'DANG_HOC'
              AND NOT EXISTS (
                  SELECT 1
                  FROM dbo.dang_ky_hoc_phan dk
                  INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
                  INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
                  WHERE dk.sinh_vien_id = sv.id
                    AND dk.trang_thai = N'DA_DANG_KY'
                    AND hp.ma_hoc_phan = N'IT101'
              )
            ORDER BY sv.id
            """
        )
        ds_sv = cur.fetchall()
        assert len(ds_sv) == 50, f"Can 50 sinh vien hop le nhung chi co {len(ds_sv)}"

        rao_chan = threading.Barrier(50)

        def tac_vu_dang_ky(sv_id: int, ma_sv: str) -> tuple[str, str]:
            conn = pyodbc.connect(chuoi_ket_noi, autocommit=True, timeout=30)
            try:
                rao_chan.wait(timeout=20)
                c = conn.cursor()
                c.execute(
                    "EXEC dbo.sp_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?, @dia_chi_ip = ?",
                    [sv_id, lop_tam_id, "10.99.0.1"],
                )
                c.fetchone()
                return ("THANH_CONG", ma_sv)
            except pyodbc.Error as exc:
                msg = str(exc)
                if "(50007)" in msg or "đủ sĩ số tối đa" in msg:
                    return ("HET_CHO", ma_sv)
                return ("LOI_KHAC", f"{ma_sv}: {msg}")
            finally:
                conn.close()

        with ThreadPoolExecutor(max_workers=50) as pool:
            ds_ket_qua = list(pool.map(lambda sv: tac_vu_dang_ky(sv[0], sv[1]), ds_sv))

        ds_thanh_cong = [x[1] for x in ds_ket_qua if x[0] == "THANH_CONG"]
        ds_het_cho = [x[1] for x in ds_ket_qua if x[0] == "HET_CHO"]
        ds_loi_khac = [x[1] for x in ds_ket_qua if x[0] == "LOI_KHAC"]

        cur.execute(
            "SELECT COUNT(*) FROM dbo.dang_ky_hoc_phan WHERE lop_hoc_phan_id = ? AND trang_thai = N'DA_DANG_KY'",
            [lop_tam_id],
        )
        so_dong_thuc_te = cur.fetchone()[0]

        return {
            "tong_luong": len(ds_ket_qua),
            "so_thanh_cong": len(ds_thanh_cong),
            "so_bi_chan_het_cho": len(ds_het_cho),
            "so_loi_khac": len(ds_loi_khac),
            "sinh_vien_trung": ds_thanh_cong,
            "chi_tiet_loi_khac": ds_loi_khac,
            "so_dong_thuc_te": so_dong_thuc_te,
        }
    finally:
        if lop_tam_id is not None:
            try:
                cur_clean = ket_noi_chinh.cursor()
                cur_clean.execute("DELETE FROM dbo.dang_ky_hoc_phan WHERE lop_hoc_phan_id = ?", [lop_tam_id])
                cur_clean.execute("DELETE FROM dbo.lop_hoc_phan WHERE id = ?", [lop_tam_id])
            except Exception:
                pass
        ket_noi_chinh.close()


if __name__ == "__main__":
    ket_qua = chay_kiem_thu_dong_thoi_50_sv()
    print("=== KET QUA KIEM THU DONG THOI 50 SV / 1 CHO TRONG ===")
    print(f"Tong luong chay dong thoi : {ket_qua['tong_luong']}")
    print(f"So dang ky thanh cong     : {ket_qua['so_thanh_cong']} ({ket_qua['sinh_vien_trung']})")
    print(f"So bi chan hop le (50007) : {ket_qua['so_bi_chan_het_cho']}")
    print(f"So loi khac (deadlock...) : {ket_qua['so_loi_khac']}")
    print(f"So dong thuc te trong DB  : {ket_qua['so_dong_thuc_te']}")
    assert ket_qua["so_thanh_cong"] == 1
    assert ket_qua["so_bi_chan_het_cho"] == 49
    assert ket_qua["so_loi_khac"] == 0
    assert ket_qua["so_dong_thuc_te"] == 1
    print("KET LUAN: PASS 100% - KHONG OVERBOOKING, KHONG DEADLOCK")

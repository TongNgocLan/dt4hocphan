from django.db import connection


def _xep_loai_hoc_luc(gpa: float) -> str:
    if gpa >= 3.60:
        return "Xuất sắc"
    if gpa >= 3.20:
        return "Giỏi"
    if gpa >= 2.50:
        return "Khá"
    if gpa >= 2.00:
        return "Trung bình"
    return "Yếu"


class KhoDangKy:
    @staticmethod
    def dang_ky_hoc_phan(sinh_vien_id: int, lop_hoc_phan_id: int, nguoi_thuc_hien_id: int, dia_chi_ip: str) -> dict:
        # Goi Stored Procedure sp_dang_ky_hoc_phan co khoa UPDLOCK, ROWLOCK chong overbooking
        with connection.cursor() as cursor:
            cursor.execute(
                """
                EXEC dbo.sp_dang_ky_hoc_phan
                    @sinh_vien_id = %s,
                    @lop_hoc_phan_id = %s,
                    @nguoi_thuc_hien_id = %s,
                    @dia_chi_ip = %s
                """,
                [sinh_vien_id, lop_hoc_phan_id, nguoi_thuc_hien_id, dia_chi_ip],
            )
            row = cursor.fetchone()
        return {
            "thanh_cong": bool(row[0]) if row else True,
            "dang_ky_id": row[1] if row else None,
            "thong_bao": row[2] if row else "Đăng ký học phần thành công.",
        }

    @staticmethod
    def huy_dang_ky_hoc_phan(
        sinh_vien_id: int,
        lop_hoc_phan_id: int,
        ly_do_huy: str,
        nguoi_thuc_hien_id: int,
        dia_chi_ip: str,
    ) -> dict:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                EXEC dbo.sp_huy_dang_ky_hoc_phan
                    @sinh_vien_id = %s,
                    @lop_hoc_phan_id = %s,
                    @ly_do_huy = %s,
                    @nguoi_thuc_hien_id = %s,
                    @dia_chi_ip = %s
                """,
                [sinh_vien_id, lop_hoc_phan_id, ly_do_huy, nguoi_thuc_hien_id, dia_chi_ip],
            )
            row = cursor.fetchone()
        return {
            "thanh_cong": bool(row[0]) if row else True,
            "dang_ky_id": row[1] if row else None,
            "thong_bao": row[2] if row else "Hủy đăng ký học phần thành công.",
        }

    @staticmethod
    def lay_thoi_khoa_bieu(sinh_vien_id: int, hoc_ky_id: int | None = None) -> list[dict]:
        dieu_kien = ["sinh_vien_id = %s"]
        tham_so: list = [sinh_vien_id]
        if hoc_ky_id:
            dieu_kien.append("hoc_ky_id = %s")
            tham_so.append(hoc_ky_id)

        sql = f"""
            SELECT
                dang_ky_id, sinh_vien_id, ma_sinh_vien, hoc_ky_id, ma_hoc_ky,
                lop_hoc_phan_id, ma_lop_hoc_phan, ma_hoc_phan, ten_hoc_phan,
                so_tin_chi, thu_tu_buoi, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc,
                tuan_bat_dau, tuan_ket_thuc, ma_phong, toa_nha, ten_giang_vien
            FROM dbo.vw_thoi_khoa_bieu_sinh_vien
            WHERE {' AND '.join(dieu_kien)}
            ORDER BY thu_trong_tuan, tiet_bat_dau, ma_hoc_phan
        """
        with connection.cursor() as cursor:
            cursor.execute(sql, tham_so)
            cot = [c[0] for c in cursor.description]
            return [dict(zip(cot, row)) for row in cursor.fetchall()]

    @staticmethod
    def lay_bang_diem(sinh_vien_id: int) -> dict:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                SELECT
                    ket_qua_id, dang_ky_id, ma_hoc_ky, nam_hoc_bat_dau, thu_tu_hoc_ky,
                    hoc_phan_id, ma_hoc_phan, ten_hoc_phan, so_tin_chi,
                    diem_chuyen_can, diem_giua_ky, diem_cuoi_ky,
                    diem_tong_ket, diem_chu, diem_he_4, dat_mon, ngay_cap_nhat
                FROM dbo.vw_bang_diem_chi_tiet
                WHERE sinh_vien_id = %s
                ORDER BY nam_hoc_bat_dau, thu_tu_hoc_ky, ma_hoc_phan
                """,
                [sinh_vien_id],
            )
            cot = [c[0] for c in cursor.description]
            ds_diem = [dict(zip(cot, row)) for row in cursor.fetchall()]

            # Tinh GPA va xep hang sinh vien trong nganh bang Window Function
            cursor.execute(
                """
                ;WITH xep_hang AS (
                    SELECT
                        sv.id,
                        sv.nganh_hoc_id,
                        dbo.fn_tinh_gpa_tich_luy(sv.id) AS gpa_tich_luy,
                        RANK() OVER (PARTITION BY sv.nganh_hoc_id ORDER BY dbo.fn_tinh_gpa_tich_luy(sv.id) DESC) AS thu_hang_nganh,
                        COUNT(*) OVER (PARTITION BY sv.nganh_hoc_id) AS tong_sv_nganh
                    FROM dbo.sinh_vien sv
                )
                SELECT gpa_tich_luy, thu_hang_nganh, tong_sv_nganh
                FROM xep_hang
                WHERE id = %s
                """,
                [sinh_vien_id],
            )
            dong_gpa = cursor.fetchone()

            cursor.execute(
                """
                SELECT nh.tong_tin_chi_yeu_cau
                FROM dbo.sinh_vien sv
                INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
                WHERE sv.id = %s
                """,
                [sinh_vien_id],
            )
            dong_tc_yc = cursor.fetchone()

        for dong in ds_diem:
            dong["diem_chuyen_can"] = float(dong["diem_chuyen_can"])
            dong["diem_giua_ky"] = float(dong["diem_giua_ky"])
            dong["diem_cuoi_ky"] = float(dong["diem_cuoi_ky"])
            dong["diem_tong_ket"] = float(dong["diem_tong_ket"])
            dong["diem_he_4"] = float(dong["diem_he_4"])
            dong["dat_mon"] = bool(dong["dat_mon"])

        gpa = float(dong_gpa[0]) if dong_gpa else 0.0
        mon_dat_duy_nhat = {d["hoc_phan_id"]: d["so_tin_chi"] for d in ds_diem if d["dat_mon"]}

        # Tong hop diem cao nhat tung hoc phan de goi y nhung mon nen hoc cai thien
        tot_nhat_theo_mon: dict[int, dict] = {}
        for d in ds_diem:
            hp_id = d["hoc_phan_id"]
            hien_tai = tot_nhat_theo_mon.get(hp_id)
            if not hien_tai or d["diem_he_4"] > hien_tai["diem_he_4"] or (
                d["diem_he_4"] == hien_tai["diem_he_4"] and d["diem_tong_ket"] > hien_tai["diem_tong_ket"]
            ):
                tot_nhat_theo_mon[hp_id] = d

        tong_tin_chi_tinh_gpa = sum(x["so_tin_chi"] for x in tot_nhat_theo_mon.values())
        goi_y_cai_thien = []
        for hp_id, d in tot_nhat_theo_mon.items():
            if d["diem_he_4"] >= 2.5:
                continue
            if not d["dat_mon"]:
                muc_uu_tien = "CAO"
                nhan_uu_tien = "Bắt buộc học lại"
                ly_do = "Điểm chưa đạt (F), cần đăng ký học lại để tích lũy tín chỉ và kéo GPA."
            elif d["diem_he_4"] <= 1.5:
                muc_uu_tien = "TRUNG_BINH"
                nhan_uu_tien = "Ưu tiên cải thiện"
                ly_do = "Điểm thấp (D / D+), được phép đăng ký học cải thiện để tăng GPA."
            else:
                muc_uu_tien = "KHUYEN_NGHI"
                nhan_uu_tien = "Nên cải thiện"
                ly_do = "Điểm trung bình (C), được phép đăng ký học cải thiện để nâng GPA."

            gpa_tang = (
                round(((4.0 - d["diem_he_4"]) * d["so_tin_chi"]) / tong_tin_chi_tinh_gpa, 2)
                if tong_tin_chi_tinh_gpa > 0
                else 0.0
            )
            goi_y_cai_thien.append(
                {
                    "hoc_phan_id": hp_id,
                    "ma_hoc_phan": d["ma_hoc_phan"],
                    "ten_hoc_phan": d["ten_hoc_phan"],
                    "so_tin_chi": d["so_tin_chi"],
                    "ma_hoc_ky_gan_nhat": d["ma_hoc_ky"],
                    "diem_tong_ket": d["diem_tong_ket"],
                    "diem_chu": d["diem_chu"],
                    "diem_he_4": d["diem_he_4"],
                    "dat_mon": d["dat_mon"],
                    "muc_uu_tien": muc_uu_tien,
                    "nhan_uu_tien": nhan_uu_tien,
                    "ly_do": ly_do,
                    "gpa_tang_du_kien": gpa_tang,
                }
            )

        goi_y_cai_thien.sort(key=lambda x: (x["diem_he_4"], -x["so_tin_chi"], x["ma_hoc_phan"]))
        tong_diem_neu_dat_a = sum(
            (4.0 if d["diem_he_4"] < 2.5 else d["diem_he_4"]) * d["so_tin_chi"]
            for d in tot_nhat_theo_mon.values()
        )
        gpa_du_kien_cai_thien = (
            round(tong_diem_neu_dat_a / tong_tin_chi_tinh_gpa, 2) if tong_tin_chi_tinh_gpa > 0 else gpa
        )

        return {
            "gpa_tich_luy": gpa,
            "xep_loai_hoc_luc": _xep_loai_hoc_luc(gpa),
            "thu_hang_nganh": int(dong_gpa[1]) if dong_gpa else None,
            "tong_sv_nganh": int(dong_gpa[2]) if dong_gpa else None,
            "so_hoc_phan_dat": len(mon_dat_duy_nhat),
            "tong_tin_chi_dat": sum(mon_dat_duy_nhat.values()),
            "tong_tin_chi_yeu_cau": int(dong_tc_yc[0]) if dong_tc_yc else 135,
            "chi_tiet": ds_diem,
            "goi_y_cai_thien": goi_y_cai_thien,
            "gpa_du_kien_cai_thien": gpa_du_kien_cai_thien,
        }

    @staticmethod
    def lay_tong_quan_sinh_vien(sinh_vien_id: int, hoc_ky_id: int | None = None) -> dict:
        with connection.cursor() as cursor:
            if not hoc_ky_id:
                cursor.execute(
                    "SELECT TOP 1 id, ma_hoc_ky, ten_hoc_ky, so_tin_chi_toi_da, dang_mo_dang_ky, han_ket_thuc_dang_ky FROM dbo.hoc_ky ORDER BY dang_mo_dang_ky DESC, nam_hoc_bat_dau DESC, thu_tu_hoc_ky DESC"
                )
            else:
                cursor.execute(
                    "SELECT id, ma_hoc_ky, ten_hoc_ky, so_tin_chi_toi_da, dang_mo_dang_ky, han_ket_thuc_dang_ky FROM dbo.hoc_ky WHERE id = %s",
                    [hoc_ky_id],
                )
            hk_row = cursor.fetchone()
            if not hk_row:
                return {}
            hk_hien_tai = {
                "id": hk_row[0],
                "ma_hoc_ky": hk_row[1],
                "ten_hoc_ky": hk_row[2],
                "so_tin_chi_toi_da": hk_row[3],
                "dang_mo_dang_ky": bool(hk_row[4]),
                "han_ket_thuc_dang_ky": hk_row[5],
            }

            cursor.execute(
                """
                SELECT ISNULL(SUM(hp.so_tin_chi), 0), COUNT(dk.id)
                FROM dbo.dang_ky_hoc_phan dk
                INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
                INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
                WHERE dk.sinh_vien_id = %s
                  AND dk.trang_thai = N'DA_DANG_KY'
                  AND lhp.hoc_ky_id = %s
                """,
                [sinh_vien_id, hk_hien_tai["id"]],
            )
            tin_chi_da_dk, so_lop_da_dk = cursor.fetchone()

            # Tinh GPA va xep hang nganh bang Window Function AVG() OVER / RANK() OVER
            cursor.execute(
                """
                ;WITH bang_gpa AS (
                    SELECT
                        sv.id,
                        dbo.fn_tinh_gpa_tich_luy(sv.id) AS gpa_tich_luy,
                        RANK() OVER (PARTITION BY sv.nganh_hoc_id ORDER BY dbo.fn_tinh_gpa_tich_luy(sv.id) DESC) AS thu_hang_nganh,
                        CAST(AVG(CAST(dbo.fn_tinh_gpa_tich_luy(sv.id) AS FLOAT)) OVER (PARTITION BY sv.nganh_hoc_id) AS DECIMAL(3,2)) AS gpa_tb_nganh
                    FROM dbo.sinh_vien sv
                )
                SELECT gpa_tich_luy, thu_hang_nganh, gpa_tb_nganh
                FROM bang_gpa
                WHERE id = %s
                """,
                [sinh_vien_id],
            )
            gpa_row = cursor.fetchone()

            cursor.execute(
                """
                SELECT COUNT(DISTINCT hp.id), ISNULL(SUM(hp.so_tin_chi), 0)
                FROM (
                    SELECT DISTINCT hp.id, hp.so_tin_chi
                    FROM dbo.ket_qua_hoc_tap kq
                    INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id
                    INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
                    INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
                    INNER JOIN dbo.thang_diem td
                        ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                           BETWEEN td.diem_toi_thieu AND td.diem_toi_da
                    WHERE dk.sinh_vien_id = %s
                      AND dk.trang_thai = N'DA_DANG_KY'
                      AND kq.trang_thai_duyet = N'DA_DUYET'
                      AND td.dat_mon = 1
                ) hp
                """,
                [sinh_vien_id],
            )
            so_hoc_phan_dat, tong_tin_chi_dat = cursor.fetchone()

            cursor.execute(
                """
                SELECT nh.tong_tin_chi_yeu_cau
                FROM dbo.sinh_vien sv
                INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
                WHERE sv.id = %s
                """,
                [sinh_vien_id],
            )
            dong_tc_yc = cursor.fetchone()

        gpa_sv = float(gpa_row[0]) if gpa_row else 0.0
        return {
            "hoc_ky": hk_hien_tai,
            "tin_chi_da_dk": int(tin_chi_da_dk or 0),
            "tin_chi_toi_da": int(hk_hien_tai["so_tin_chi_toi_da"]),
            "so_lop_da_dk": int(so_lop_da_dk or 0),
            "gpa_tich_luy": gpa_sv,
            "xep_loai_hoc_luc": _xep_loai_hoc_luc(gpa_sv),
            "thu_hang_nganh": int(gpa_row[1]) if gpa_row else None,
            "gpa_tb_nganh": float(gpa_row[2]) if gpa_row and gpa_row[2] is not None else 0.0,
            "so_hoc_phan_dat": int(so_hoc_phan_dat or 0),
            "tong_tin_chi_dat": int(tong_tin_chi_dat or 0),
            "tong_tin_chi_yeu_cau": int(dong_tc_yc[0]) if dong_tc_yc else 135,
        }

    @staticmethod
    def lay_lich_su_dang_ky(sinh_vien_id: int, hoc_ky_id: int | None = None) -> list[dict]:
        dieu_kien = ["dk.sinh_vien_id = %s"]
        tham_so: list = [sinh_vien_id]
        if hoc_ky_id:
            dieu_kien.append("lhp.hoc_ky_id = %s")
            tham_so.append(hoc_ky_id)

        sql = f"""
            SELECT TOP (30)
                dk.id AS dang_ky_id,
                dk.trang_thai,
                dk.thoi_gian_dang_ky,
                dk.thoi_gian_huy,
                dk.ly_do_huy,
                lhp.id AS lop_hoc_phan_id,
                lhp.ma_lop_hoc_phan,
                hp.ma_hoc_phan,
                hp.ten_hoc_phan,
                hp.so_tin_chi,
                hk.ma_hoc_ky
            FROM dbo.dang_ky_hoc_phan dk
            INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
            INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
            INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
            WHERE {' AND '.join(dieu_kien)}
            ORDER BY COALESCE(dk.thoi_gian_huy, dk.thoi_gian_dang_ky) DESC, dk.id DESC
        """
        with connection.cursor() as cursor:
            cursor.execute(sql, tham_so)
            cot = [c[0] for c in cursor.description]
            return [dict(zip(cot, row)) for row in cursor.fetchall()]

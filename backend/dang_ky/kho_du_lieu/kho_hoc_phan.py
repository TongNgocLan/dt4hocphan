from django.db import connection, transaction
from django.db.models import Q
from dang_ky.models import DangKyHocPhan, HocKy, HocPhan, KetQuaHocTap, LichHoc, LopHocPhan, PhongHoc, TienQuyet


class KhoHocPhan:
    @staticmethod
    def lay_danh_sach_hoc_ky():
        return list(
            HocKy.objects.order_by("-nam_hoc_bat_dau", "-thu_tu_hoc_ky").values(
                "id",
                "ma_hoc_ky",
                "ten_hoc_ky",
                "nam_hoc_bat_dau",
                "nam_hoc_ket_thuc",
                "thu_tu_hoc_ky",
                "ngay_bat_dau",
                "ngay_ket_thuc",
                "han_bat_dau_dang_ky",
                "han_ket_thuc_dang_ky",
                "so_tin_chi_toi_da",
                "dang_mo_dang_ky",
            )
        )

    @staticmethod
    def tao_hoc_ky(du_lieu: dict) -> HocKy:
        return HocKy.objects.create(**du_lieu)

    @staticmethod
    @transaction.atomic
    def cap_nhat_hoc_ky(hoc_ky_id: int, du_lieu: dict) -> HocKy | None:
        hk = HocKy.objects.filter(id=hoc_ky_id).first()
        if not hk:
            return None
        for k, v in du_lieu.items():
            setattr(hk, k, v)
        hk.save()

        # Dong bo trang thai cac lop hoc phan trong ky khi dong hoac mo cong dang ky
        if "dang_mo_dang_ky" in du_lieu:
            if du_lieu["dang_mo_dang_ky"]:
                LopHocPhan.objects.filter(hoc_ky_id=hk.id, trang_thai="DA_KHOA").update(trang_thai="MO_DANG_KY")
            else:
                LopHocPhan.objects.filter(hoc_ky_id=hk.id, trang_thai="MO_DANG_KY").update(trang_thai="DA_KHOA")
        return hk

    @staticmethod
    def lay_danh_sach_phong_hoc():
        return list(
            PhongHoc.objects.order_by("ma_phong").values(
                "id", "ma_phong", "toa_nha", "tang", "suc_chua", "loai_phong", "dang_hoat_dong"
            )
        )

    @staticmethod
    def lay_danh_sach_hoc_phan(tu_khoa: str = "", khoa_id: int | None = None):
        queryset = HocPhan.objects.select_related("khoa").order_by("ma_hoc_phan")
        if tu_khoa:
            queryset = queryset.filter(Q(ma_hoc_phan__icontains=tu_khoa) | Q(ten_hoc_phan__icontains=tu_khoa))
        if khoa_id:
            queryset = queryset.filter(khoa_id=khoa_id)
        return list(
            queryset.values(
                "id",
                "ma_hoc_phan",
                "ten_hoc_phan",
                "khoa_id",
                "khoa__ma_khoa",
                "khoa__ten_khoa",
                "so_tin_chi",
                "so_tiet_ly_thuyet",
                "so_tiet_thuc_hanh",
                "trong_so_qua_trinh",
                "mo_ta",
                "dang_ap_dung",
            )
        )

    @staticmethod
    def tao_hoc_phan(du_lieu: dict) -> HocPhan:
        return HocPhan.objects.create(**du_lieu)

    @staticmethod
    def cap_nhat_hoc_phan(hoc_phan_id: int, du_lieu: dict) -> HocPhan | None:
        hp = HocPhan.objects.filter(id=hoc_phan_id).first()
        if not hp:
            return None
        for k, v in du_lieu.items():
            setattr(hp, k, v)
        hp.save()
        return hp

    @staticmethod
    def lay_chuoi_tien_quyet(hoc_phan_id: int, sinh_vien_id: int | None = None) -> dict | None:
        hp = HocPhan.objects.filter(id=hoc_phan_id).values("id", "ma_hoc_phan", "ten_hoc_phan", "so_tin_chi").first()
        if not hp:
            return None

        # Goi ham TVF Recursive CTE da lap trinh o tang SQL Server
        with connection.cursor() as cursor:
            cursor.execute(
                """
                SELECT
                    cap_do, hoc_phan_cha_id, ma_hoc_phan_cha,
                    hoc_phan_tien_quyet_id, ma_hoc_phan, ten_hoc_phan,
                    so_tin_chi, loai_rang_buoc, diem_toi_thieu_dat, duong_dan
                FROM dbo.fn_lay_chuoi_tien_quyet(%s)
                ORDER BY cap_do, duong_dan
                """,
                [hoc_phan_id],
            )
            cot = [c[0] for c in cursor.description]
            ds_chuoi = [dict(zip(cot, row)) for row in cursor.fetchall()]

            ds_dat_id: set[int] = set()
            if sinh_vien_id and ds_chuoi:
                cursor.execute(
                    """
                    SELECT DISTINCT hp.id
                    FROM dbo.ket_qua_hoc_tap kq
                    INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id
                    INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
                    INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
                    INNER JOIN dbo.thang_diem td
                        ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                           BETWEEN td.diem_toi_thieu AND td.diem_toi_da
                    WHERE dk.sinh_vien_id = %s
                      AND dk.trang_thai = N'DA_DANG_KY'
                      AND td.dat_mon = 1
                    """,
                    [sinh_vien_id],
                )
                ds_dat_id = {row[0] for row in cursor.fetchall()}

        for muc in ds_chuoi:
            muc["diem_toi_thieu_dat"] = float(muc["diem_toi_thieu_dat"])
            muc["da_dat"] = muc["hoc_phan_tien_quyet_id"] in ds_dat_id if sinh_vien_id else None

        # Lay danh sach rang buoc truc tiep co id de bo phan dao tao quan ly them/xoa
        ds_truc_tiep = list(
            TienQuyet.objects.filter(hoc_phan_id=hoc_phan_id)
            .select_related("hoc_phan_tien_quyet")
            .values(
                "id",
                "hoc_phan_tien_quyet_id",
                "hoc_phan_tien_quyet__ma_hoc_phan",
                "hoc_phan_tien_quyet__ten_hoc_phan",
                "loai_rang_buoc",
                "diem_toi_thieu_dat",
            )
        )
        for item in ds_truc_tiep:
            item["diem_toi_thieu_dat"] = float(item["diem_toi_thieu_dat"])

        return {"hoc_phan": hp, "chuoi_tien_quyet": ds_chuoi, "rang_buoc_truc_tiep": ds_truc_tiep}

    @staticmethod
    def tao_tien_quyet(du_lieu: dict) -> TienQuyet:
        return TienQuyet.objects.create(**du_lieu)

    @staticmethod
    def xoa_tien_quyet(tien_quyet_id: int) -> bool:
        so_xoa, _ = TienQuyet.objects.filter(id=tien_quyet_id).delete()
        return so_xoa > 0

    @staticmethod
    def lay_danh_sach_lop_hoc_phan(
        hoc_ky_id: int | None = None,
        tu_khoa: str = "",
        ma_khoa: str = "",
        sinh_vien_id: int | None = None,
        thu_trong_tuan: int | None = None,
    ) -> list[dict]:
        # Truy van View vw_lop_hoc_phan_con_cho voi tham so hoa hoan toan
        dieu_kien = ["1 = 1"]
        tham_so: list = []

        if hoc_ky_id:
            dieu_kien.append("v.hoc_ky_id = %s")
            tham_so.append(hoc_ky_id)
        if ma_khoa:
            dieu_kien.append("v.ma_khoa = %s")
            tham_so.append(ma_khoa)
        if thu_trong_tuan:
            dieu_kien.append(
                "EXISTS (SELECT 1 FROM dbo.lich_hoc lh_loc WHERE lh_loc.lop_hoc_phan_id = v.lop_hoc_phan_id AND lh_loc.thu_trong_tuan = %s)"
            )
            tham_so.append(thu_trong_tuan)
        if tu_khoa:
            mau = f"%{tu_khoa.strip()}%"
            dieu_kien.append("(v.ma_lop_hoc_phan LIKE %s OR v.ma_hoc_phan LIKE %s OR v.ten_hoc_phan LIKE %s)")
            tham_so.extend([mau, mau, mau])

        sql = f"""
            SELECT
                v.lop_hoc_phan_id, v.ma_lop_hoc_phan, v.trang_thai_lop,
                v.si_so_toi_da, v.so_da_dang_ky, v.so_cho_con_lai,
                v.hoc_phan_id, v.ma_hoc_phan, v.ten_hoc_phan, v.so_tin_chi,
                hp.mo_ta, hp.trong_so_qua_trinh,
                v.ma_khoa, v.ten_khoa, v.hoc_ky_id, v.ma_hoc_ky, v.ten_hoc_ky,
                v.dang_mo_dang_ky, v.giang_vien_id, v.ma_giang_vien, v.ten_giang_vien,
                v.lich_hoc_tom_tat, v.phong_hoc_tom_tat
            FROM dbo.vw_lop_hoc_phan_con_cho v
            INNER JOIN dbo.hoc_phan hp ON hp.id = v.hoc_phan_id
            WHERE {' AND '.join(dieu_kien)}
            ORDER BY v.so_cho_con_lai ASC, v.ma_hoc_phan ASC
        """
        with connection.cursor() as cursor:
            cursor.execute(sql, tham_so)
            cot = [c[0] for c in cursor.description]
            ket_qua = [dict(zip(cot, row)) for row in cursor.fetchall()]

            if not ket_qua:
                return []

            ds_lop_id = [d["lop_hoc_phan_id"] for d in ket_qua]
            placeholders_lop = ", ".join(["%s"] * len(ds_lop_id))
            cursor.execute(
                f"""
                SELECT
                    lh.id, lh.lop_hoc_phan_id, lh.thu_tu_buoi,
                    lh.thu_trong_tuan, lh.tiet_bat_dau,
                    lh.tiet_ket_thuc, lh.tuan_bat_dau, lh.tuan_ket_thuc,
                    ph.ma_phong, ph.toa_nha
                FROM dbo.lich_hoc lh
                INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
                WHERE lh.lop_hoc_phan_id IN ({placeholders_lop})
                ORDER BY lh.thu_tu_buoi
                """,
                ds_lop_id,
            )
            buoi_theo_lop: dict[int, list[dict]] = {}
            for r in cursor.fetchall():
                buoi_theo_lop.setdefault(r[1], []).append(
                    {
                        "id": r[0],
                        "thu_tu_buoi": r[2],
                        "thu": r[3],
                        "tiet_bd": r[4],
                        "tiet_kt": r[5],
                        "tuan_bd": r[6],
                        "tuan_kt": r[7],
                        "phong": r[8],
                        "toa_nha": r[9],
                    }
                )

            lop_da_dk: set[int] = set()
            mon_da_dk_hk: set[tuple[int, int]] = set()
            lich_da_dk: list[dict] = []
            diem_cao_nhat_mon: dict[int, float] = {}
            mon_da_dat: set[int] = set()

            if sinh_vien_id:
                cursor.execute(
                    """
                    SELECT
                        dk.lop_hoc_phan_id, lhp.hoc_ky_id, lhp.hoc_phan_id,
                        hp.ma_hoc_phan, hp.ten_hoc_phan,
                        lh.thu_trong_tuan, lh.tiet_bat_dau, lh.tiet_ket_thuc,
                        lh.tuan_bat_dau, lh.tuan_ket_thuc
                    FROM dbo.dang_ky_hoc_phan dk
                    INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
                    INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
                    LEFT JOIN dbo.lich_hoc lh ON lh.lop_hoc_phan_id = lhp.id
                    WHERE dk.sinh_vien_id = %s
                      AND dk.trang_thai = N'DA_DANG_KY'
                      AND lhp.trang_thai <> N'DA_HUY'
                    """,
                    [sinh_vien_id],
                )
                for r in cursor.fetchall():
                    lop_da_dk.add(r[0])
                    mon_da_dk_hk.add((r[1], r[2]))
                    if r[5] is not None:
                        lich_da_dk.append(
                            {
                                "hoc_ky_id": r[1],
                                "lop_hoc_phan_id": r[0],
                                "ma_hoc_phan": r[3],
                                "ten_hoc_phan": r[4],
                                "thu": r[5],
                                "tiet_bd": r[6],
                                "tiet_kt": r[7],
                                "tuan_bd": r[8],
                                "tuan_kt": r[9],
                            }
                        )

                cursor.execute(
                    """
                    SELECT hp.id, MAX(td.diem_he_4), MAX(CAST(td.dat_mon AS INT))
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
                    GROUP BY hp.id
                    """,
                    [sinh_vien_id],
                )
                for r in cursor.fetchall():
                    diem_cao_nhat_mon[r[0]] = float(r[1])
                    if r[2] == 1:
                        mon_da_dat.add(r[0])

        muc_diem_chu = {
            4.0: "A",
            3.5: "B+",
            3.0: "B",
            2.5: "C+",
            2.0: "C",
            1.5: "D+",
            1.0: "D",
            0.0: "F",
        }

        for dong in ket_qua:
            dong["trong_so_qua_trinh"] = float(dong["trong_so_qua_trinh"])
            dong["ds_buoi_hoc"] = buoi_theo_lop.get(dong["lop_hoc_phan_id"], [])
            dong["da_dang_ky"] = dong["lop_hoc_phan_id"] in lop_da_dk

            if not sinh_vien_id:
                continue

            max_he_4 = diem_cao_nhat_mon.get(dong["hoc_phan_id"])
            diem_chu_cu = muc_diem_chu.get(round(max_he_4, 1), "") if max_he_4 is not None else ""
            da_dat_tu_c_cong = max_he_4 is not None and max_he_4 >= 2.5
            cho_phep_hoc_lai = max_he_4 is not None and max_he_4 <= 2.0

            dong["da_hoc_truoc_do"] = max_he_4 is not None
            dong["da_dat_truoc_do"] = dong["hoc_phan_id"] in mon_da_dat
            dong["diem_chu_cu"] = diem_chu_cu
            dong["cho_phep_hoc_lai"] = cho_phep_hoc_lai
            dong["da_dang_ky_cung_mon"] = (not dong["da_dang_ky"]) and (
                (dong["hoc_ky_id"], dong["hoc_phan_id"]) in mon_da_dk_hk
            )

            trung_lich = None
            if not dong["da_dang_ky"]:
                for buoi in dong["ds_buoi_hoc"]:
                    for lich_cu in lich_da_dk:
                        if (
                            lich_cu["hoc_ky_id"] == dong["hoc_ky_id"]
                            and lich_cu["thu"] == buoi["thu"]
                            and buoi["tiet_bd"] <= lich_cu["tiet_kt"]
                            and lich_cu["tiet_bd"] <= buoi["tiet_kt"]
                            and buoi["tuan_bd"] <= lich_cu["tuan_kt"]
                            and lich_cu["tuan_bd"] <= buoi["tuan_kt"]
                        ):
                            trung_lich = {
                                "ma_hoc_phan": lich_cu["ma_hoc_phan"],
                                "ten_hoc_phan": lich_cu["ten_hoc_phan"],
                                "thu": lich_cu["thu"],
                                "tiet_bd": lich_cu["tiet_bd"],
                                "tiet_kt": lich_cu["tiet_kt"],
                            }
                            break
                    if trung_lich:
                        break
            dong["trung_lich_voi"] = trung_lich

            if dong["da_dang_ky"]:
                dong["trang_thai_sv"] = "DA_DANG_KY"
                dong["ly_do_chan"] = ""
            elif da_dat_tu_c_cong:
                dong["trang_thai_sv"] = "DA_HOAN_THANH"
                dong["ly_do_chan"] = f"Đã đạt điểm {diem_chu_cu}, chỉ học lại các môn từ điểm C trở xuống."
            elif not dong["dang_mo_dang_ky"] or dong["trang_thai_lop"] != "MO_DANG_KY":
                dong["trang_thai_sv"] = "DA_KHOA"
                dong["ly_do_chan"] = "Lớp hoặc học kỳ hiện chưa mở đăng ký."
            elif dong["da_dang_ky_cung_mon"]:
                dong["trang_thai_sv"] = "DA_DK_CUNG_MON"
                dong["ly_do_chan"] = "Bạn đã đăng ký một lớp khác của học phần này trong kỳ."
            elif trung_lich:
                dong["trang_thai_sv"] = "TRUNG_LICH"
                dong["ly_do_chan"] = (
                    f"Trùng Thứ {trung_lich['thu']} (tiết {trung_lich['tiet_bd']}-{trung_lich['tiet_kt']}) với {trung_lich['ma_hoc_phan']}"
                )
            elif dong["so_cho_con_lai"] <= 0:
                dong["trang_thai_sv"] = "HET_CHO"
                dong["ly_do_chan"] = "Lớp học phần đã đủ sĩ số tối đa."
            else:
                dong["trang_thai_sv"] = "DU_DIEU_KIEN"
                dong["ly_do_chan"] = ""

            dong["du_dieu_kien"] = dong["trang_thai_sv"] == "DU_DIEU_KIEN"
        return ket_qua

    @staticmethod
    def tao_lop_hoc_phan(du_lieu: dict) -> LopHocPhan:
        dl = dict(du_lieu)
        hk = HocKy.objects.filter(id=dl["hoc_ky_id"]).first()
        if hk and not hk.dang_mo_dang_ky and dl.get("trang_thai", "MO_DANG_KY") == "MO_DANG_KY":
            dl["trang_thai"] = "DA_KHOA"
        return LopHocPhan.objects.create(**dl)

    @staticmethod
    @transaction.atomic
    def cap_nhat_lop_hoc_phan(lop_id: int, du_lieu: dict) -> LopHocPhan | None:
        lop = LopHocPhan.objects.filter(id=lop_id).first()
        if not lop:
            return None

        if "si_so_toi_da" in du_lieu:
            so_dk_hien_tai = DangKyHocPhan.objects.filter(lop_hoc_phan_id=lop.id, trang_thai="DA_DANG_KY").count()
            if int(du_lieu["si_so_toi_da"]) < so_dk_hien_tai:
                raise ValueError(
                    f"Sĩ số tối đa không thể nhỏ hơn số sinh viên đã đăng ký hiện tại ({so_dk_hien_tai})."
                )

        if "giang_vien_id" in du_lieu and int(du_lieu["giang_vien_id"]) != lop.giang_vien_id:
            gv_moi_id = int(du_lieu["giang_vien_id"])
            ds_buoi = list(LichHoc.objects.filter(lop_hoc_phan_id=lop.id))
            for buoi in ds_buoi:
                trung = (
                    LichHoc.objects.filter(
                        lop_hoc_phan__hoc_ky_id=lop.hoc_ky_id,
                        lop_hoc_phan__giang_vien_id=gv_moi_id,
                        thu_trong_tuan=buoi.thu_trong_tuan,
                        tiet_bat_dau__lte=buoi.tiet_ket_thuc,
                        tiet_ket_thuc__gte=buoi.tiet_bat_dau,
                        tuan_bat_dau__lte=buoi.tuan_ket_thuc,
                        tuan_ket_thuc__gte=buoi.tuan_bat_dau,
                    )
                    .exclude(lop_hoc_phan_id=lop.id)
                    .exclude(lop_hoc_phan__trang_thai="DA_HUY")
                    .exists()
                )
                if trung:
                    raise ValueError("Giảng viên mới bị trùng lịch dạy với lớp học phần khác trong cùng học kỳ.")

        for k, v in du_lieu.items():
            setattr(lop, k, v)
        lop.save()
        return lop

    @staticmethod
    @transaction.atomic
    def xoa_lop_hoc_phan(lop_id: int) -> tuple[bool, str]:
        lop = LopHocPhan.objects.filter(id=lop_id).first()
        if not lop:
            return False, "Không tìm thấy lớp học phần."

        co_dk_hieu_luc = DangKyHocPhan.objects.filter(lop_hoc_phan_id=lop.id, trang_thai="DA_DANG_KY").exists()
        co_diem = KetQuaHocTap.objects.filter(dang_ky__lop_hoc_phan_id=lop.id).exists()
        if co_dk_hieu_luc or co_diem:
            raise ValueError("Không thể xóa lớp học phần đang có sinh viên đăng ký hoặc đã có kết quả học tập.")

        DangKyHocPhan.objects.filter(lop_hoc_phan_id=lop.id, trang_thai="DA_HUY").delete()
        lop.delete()
        return True, "Đã xóa lớp học phần thành công."

    @staticmethod
    def lay_lich_hoc_cua_lop(lop_id: int):
        return list(
            LichHoc.objects.filter(lop_hoc_phan_id=lop_id)
            .select_related("phong_hoc")
            .order_by("thu_tu_buoi")
            .values(
                "id",
                "lop_hoc_phan_id",
                "thu_tu_buoi",
                "phong_hoc_id",
                "phong_hoc__ma_phong",
                "phong_hoc__toa_nha",
                "thu_trong_tuan",
                "tiet_bat_dau",
                "tiet_ket_thuc",
                "tuan_bat_dau",
                "tuan_ket_thuc",
            )
        )

    @staticmethod
    def tao_lich_hoc(du_lieu: dict) -> LichHoc:
        # Trigger trg_chan_trung_lich_va_phong se kiem tra xung dot phong/giang vien khi INSERT
        return LichHoc.objects.create(**du_lieu)

    @staticmethod
    def xoa_lich_hoc(lich_hoc_id: int) -> bool:
        so_xoa, _ = LichHoc.objects.filter(id=lich_hoc_id).delete()
        return so_xoa > 0

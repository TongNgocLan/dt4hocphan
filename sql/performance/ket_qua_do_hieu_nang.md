# Kết quả đo hiệu năng chỉ mục trên bảng `nhat_ky_kiem_toan` (105.000+ dòng)

Phép đo thực hiện trực tiếp trên Microsoft SQL Server 2022 Docker (`dt4hocphan`) bằng [002_do_hieu_nang_truy_van.sql](file:///c:/Users/LeDucBinh/Desktop/dt4hocphan/sql/performance/002_do_hieu_nang_truy_van.sql) với `CHECKPOINT; DBCC DROPCLEANBUFFERS;` và `SET STATISTICS IO, TIME ON;` trước và sau khi áp dụng 6 chỉ mục trong [001_chi_muc_toi_uu.sql](file:///c:/Users/LeDucBinh/Desktop/dt4hocphan/sql/performance/001_chi_muc_toi_uu.sql).

## Bảng tổng hợp so sánh

| Truy vấn | Chỉ mục áp dụng | Logical Reads (Trước → Sau) | Mức giảm Logical Reads | CPU / Elapsed (Trước → Sau) |
| :--- | :--- | :---: | :---: | :---: |
| **Truy vấn 1** (Lọc bảng + hành động + khoảng giờ) | `ix_nhat_ky_bang_hanh_dong_thoi_gian` (Composite + Covering `INCLUDE`) | `2.522` → `22` | **-99,1%** | `31 ms / 37 ms` → `1 ms / 1 ms` |
| **Truy vấn 2** (Lọc sự cố `THAT_BAI` gần đây) | `ix_nhat_ky_that_bai_filtered` (Filtered `WHERE` + Covering) | `2.522` → `28` | **-98,9%** | `28 ms / 27 ms` → `2 ms / 1 ms` |
| **Truy vấn 3** (Thống kê thao tác theo `tai_khoan_id`) | `ix_nhat_ky_tai_khoan_thoi_gian` (Composite + Covering `INCLUDE`) | `273` → `6` | **-97,8%** | `1 ms / 2 ms` → `3 ms / 1 ms` |

---

## Log đo thực tế TRƯỚC khi tạo chỉ mục

```text
=== TRUY VAN 1 ===
Table 'Worktable'. Scan count 0, logical reads 0, physical reads 0, read-ahead reads 0.
Table 'nhat_ky_kiem_toan'. Scan count 1, logical reads 2522, physical reads 0, read-ahead reads 923.
 SQL Server Execution Times:
   CPU time = 31 ms,  elapsed time = 37 ms.

=== TRUY VAN 2 ===
Table 'Worktable'. Scan count 0, logical reads 0, physical reads 0, read-ahead reads 0.
Table 'nhat_ky_kiem_toan'. Scan count 1, logical reads 2522, physical reads 0, read-ahead reads 0.
 SQL Server Execution Times:
   CPU time = 28 ms,  elapsed time = 27 ms.

=== TRUY VAN 3 ===
Table 'Worktable'. Scan count 0, logical reads 0, physical reads 0, read-ahead reads 0.
Table 'nhat_ky_kiem_toan'. Scan count 1, logical reads 273, physical reads 4, read-ahead reads 0.
 SQL Server Execution Times:
   CPU time = 1 ms,  elapsed time = 2 ms.
```

## Log đo thực tế SAU khi tạo chỉ mục

```text
=== TRUY VAN 1 ===
Table 'nhat_ky_kiem_toan'. Scan count 1, logical reads 22, physical reads 1, read-ahead reads 19.
 SQL Server Execution Times:
   CPU time = 1 ms,  elapsed time = 1 ms.

=== TRUY VAN 2 ===
Table 'nhat_ky_kiem_toan'. Scan count 1, logical reads 28, physical reads 1, read-ahead reads 25.
 SQL Server Execution Times:
   CPU time = 2 ms,  elapsed time = 1 ms.

=== TRUY VAN 3 ===
Table 'Worktable'. Scan count 0, logical reads 0, physical reads 0, read-ahead reads 0.
Table 'nhat_ky_kiem_toan'. Scan count 1, logical reads 6, physical reads 3, read-ahead reads 2.
 SQL Server Execution Times:
   CPU time = 3 ms,  elapsed time = 1 ms.
```

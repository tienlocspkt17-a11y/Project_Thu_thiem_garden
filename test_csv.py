import pandas as pd
import os
import time

def kiem_tra_file_census(file_path):
    print(f"🚀 Đang bắt đầu kiểm tra file: {file_path}")
    print("-" * 50)
    
    # 1. KIỂM TRA TỒN TẠI & KÍCH THƯỚC FILE
    if not os.path.exists(file_path):
        print(f"❌ Lỗi: Không tìm thấy file tại đường dẫn này.")
        return
    
    file_size_gb = os.path.getsize(file_path) / (1024**3)
    print(f"📦 Kích thước file: {file_size_gb:.2f} GB")

    start_time = time.time()

    # 2. ĐỌC HEADER ĐỂ LẤY DANH SÁCH BIẾN
    # (Chỉ đọc dòng đầu tiên, tốn 0 giây)
    try:
        df_header = pd.read_csv(file_path, nrows=0)
        all_columns = df_header.columns.tolist()
        print(f"📋 Danh sách tất cả các biến ({len(all_columns)} biến):")
        print(f"   {all_columns}")
        print("-" * 50)
    except Exception as e:
        print(f"❌ Lỗi không đọc được Header: {e}")
        return

    # 3. ĐẾM TỔNG SỐ DÒNG (Dùng chunking để không nổ RAM)
    # Chúng ta dùng cột đầu tiên để đếm cho nhanh
    print("⏳ Đang đếm tổng số dòng dữ liệu (Bước này hơi lâu chút)...")
    total_rows = 0
    chunk_size = 500000 # Đọc mỗi lần 500k dòng
    
    # Dùng cột đầu tiên (thường là COUNTRY hoặc YEAR) để đếm
    first_col = all_columns[0] 
    
    for chunk in pd.read_csv(file_path, usecols=[first_col], chunksize=chunk_size):
        total_rows += len(chunk)
    
    print(f"✅ TỔNG SỐ DÒNG DỮ LIỆU: {total_rows:,} dòng")
    print("-" * 50)

    # 4. KIỂM TRA CÁC BIẾN QUAN TRỌNG (Phân phối giá trị)
    # Bạn có thể thêm/bớt tên biến vào danh sách này
    important_vars = [
        'YEAR',      # Năm điều tra
        'GEO1_VN',   # Tỉnh thành
        'SEX',       # Giới tính
        'MARST',     # Hôn nhân
        'URBAN',     # Thành thị/Nông thôn
        'EDATTAIN',  # Học vấn
        'CHBORN'     # Số con
    ]

    print("🔍 PHÂN TÍCH CHI TIẾT CÁC BIẾN QUAN TRỌNG:")
    
    for var in important_vars:
        if var in all_columns:
            print(f"\n👉 Biến: [{var}]")
            try:
                # Chỉ tải đúng 1 cột này lên RAM -> Siêu nhẹ
                df_col = pd.read_csv(file_path, usecols=[var])
                
                # Đếm số lượng giá trị duy nhất (Unique)
                unique_count = df_col[var].nunique()
                print(f"   - Số lượng loại giá trị (Unique): {unique_count}")
                
                # Hiện thống kê phân phối (Top 10 giá trị xuất hiện nhiều nhất)
                value_counts = df_col[var].value_counts().sort_index()
                
                print(f"   - Chi tiết phân phối (Giá trị: Số lần xuất hiện):")
                # Nếu ít loại (như Năm, Giới tính) thì in hết
                if unique_count < 20:
                    print(value_counts)
                else:
                    # Nếu nhiều loại (như Tỉnh thành) thì in tóm tắt
                    print(value_counts.head(10))
                    print(f"   ... và {unique_count - 10} giá trị khác.")
                    
            except Exception as e:
                print(f"   ⚠️ Không đọc được biến này: {e}")
        else:
            print(f"\n⚠️ Biến [{var}] không có trong file này (Kiểm tra lại tên cột).")

    end_time = time.time()
    print("-" * 50)
    print(f"✅ Hoàn thành kiểm tra trong {end_time - start_time:.2f} giây.")

# --- CHẠY HÀM ---
# Thay đường dẫn file của bạn vào đây
file_path_cua_ban = "/Users/locnguyen/Downloads/ipumsi_00002.csv"

kiem_tra_file_census(file_path_cua_ban)
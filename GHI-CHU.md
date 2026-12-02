# Ghi chú làm việc – Di Động Việt (DDV)

> File này tóm tắt các cuộc trò chuyện với Claude để máy khác (hoặc chat mới) nắm lại bối cảnh.
> **Không ghi mật khẩu, token hay API key vào đây.** Giờ ghi theo giờ Việt Nam.

## 02/12/2026 (làm trên MacBook)

### Kết nối API (chat "Ads setup")
- Đã kết nối được cả 3 nguồn, **chỉ đọc**, không thay đổi gì trên tài khoản:
  - **GA4** – property 280321569.
  - **Google Ads** – MCC 8064199954, 10 tài khoản đang hoạt động (Branding, C Brand, DJI, Non-Phone, Phụ Kiện, Samsung Mới, TB Công nghệ, Vertu, iPhone Cũ, iPhone Mới). Hiện chạy được không cần developer token.
  - **Facebook Ads** – business 1058519611279499, system user DigitalAdsOperations, 17 tài khoản quảng cáo (VND).
- Thông tin đăng nhập nằm trong file `.env` ở thư mục gốc dự án (git bỏ qua, mỗi máy tự có). Máy Mac không có PowerShell nên có thêm bản Python: `tools/test_connections.py` (tương đương `tools/test-connections.ps1`).

### Bức tranh 30 ngày (≈ 01/11 – 01/12/2026)
- **Website (GA4):** ~1,03 triệu phiên, 718 nghìn người dùng, 2.204 đơn, ~47 tỷ doanh thu online. ~78% phiên từ điện thoại; TP.HCM gần một nửa. Mỗi ngày ~30–41 nghìn phiên, doanh thu ~2,0–2,9 tỷ.
- **Chi quảng cáo:** Google ~485 triệu, Facebook ~867 triệu → tổng ~1,35 tỷ.
- **Bán chạy:** iPhone 18 Pro Max và 17 Pro Max chiếm phần lớn doanh thu online.
- **Cách tổ chức tài khoản:** chia theo ngành hàng (iPhone Mới, Máy Cũ, Samsung Mới, Vertu, C Brand, Non-Phone, Phụ kiện, TB Công nghệ, DJI, BEAR, Branding/Promotion). Facebook có thêm tài khoản theo vùng (Miền Tây, Miền Trung, Miền Đông, HCM 3), phần lớn không chi tiền.
- **Tên campaign:** `Ngành - Sản phẩm_Kênh_Chủ đề_Người phụ trách_ngày`. Kênh: SEM, Pmax, Demand Gen, GDN, Mess, Traffic, Conversion. Người phụ trách: Linh, Hiền.
- **Google:** chi nhiều nhất iPhone Mới (Pmax, 207tr), Vertu (104tr), Branding (101tr).
- **Facebook:** ~40% ngân sách cho Messenger, 33% Traffic, chỉ ~27% Sales.
- **Lưu ý số liệu:** chuyển đổi Google Ads đang bị thổi phồng vì tính cả các hành động nhỏ (thêm vào giỏ…) – cần xem lại cài đặt chuyển đổi chính.

### ⚠️ Việc bảo mật nên làm
Client secret, refresh token Google và Facebook system user token đã bị dán vào chat. Khi tiện nên **tạo lại (rotate)** các khóa này rồi cập nhật vào `.env`.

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

## 05/12/2026 – Perf iPhone Mới (Windows)
- Script mới `tools/perf-account.ps1`: perf 1 ngành hàng trên Google + Meta (mặc định iPhone Mới, 7 ngày đến hôm qua so với 7 ngày trước, kèm MTD). Đổi ngành bằng `-GadsId/-FbId/-Name`. Chỉ đọc.
- Kỳ 28/11–04/12 so với 21–27/11: Google chi 37,6tr (−24%), click +30%, CPC 7,2k→4,2k, conv 106 (−30%). Meta chi 68,4tr (−12%), 3.292 mess (−6%, 20,8k/mess), 19 purchase (−46%).
- Google đang tính 2 action mua hàng cùng lúc ("Purchase-Total Value" + "Purchase - GA4") → conv/ROAS có thể bị đếm đôi.
- Kiểm tra account iPhone Mới (05/12, 14 ngày 21/11–04/12): đã xác nhận đếm đôi. Google báo 257 conv (tag 213 + GA4 import 44) trong khi GA4 last-click google/cpc chỉ có 199 đơn, tức dư khoảng 21%. Cả 2 Pmax đang dùng Maximize Conversions (theo số đơn), mục tiêu Purchase. Tag "Purchase-Total Value" nằm ở tài khoản 8457172119, không phải MCC.
- Tính theo GA4: 17 Pro Max có CPA khoảng 491k, ROAS khoảng 67; 18 Pro Max có CPA khoảng 415k, ROAS khoảng 85. Chênh lệch nhỏ hơn nhiều so với số Google báo.
- Meta: 12 campaign đang chạy, không có QC bị từ chối. 9 campaign Mess cùng nhắm Mass HCM/HN/ĐN 20–55 nên chồng tệp. KickSale 04/12 có chi phí/mess cao (36–44k).

- Chi iPhone Mới so cùng kỳ (Google + Meta): 01–04/12 chi 57,2tr, cao hơn 15% so với 01–04/11 nhưng thấp hơn 58% so với 01–04/12/2025 (136,2tr). Tháng 11/2026 chi 490tr, thấp hơn 57,5% so với tháng 11/2025 (1,15 tỷ). Chi tiêu giảm dần suốt năm 2026, thấp nhất vào tháng 10 (354tr). Conv Google không so được với năm trước vì cài đặt chuyển đổi đã thay đổi.

- Camp Meta "Apple - iPhone Mới_Reach_iPhone18_Linh_0312" (check 05/12): Awareness/Reach, CBO 200k/ngày, chạy từ 14:58 ngày 03/12. Chi 310k, reach 54,7k, CPM 5,5k, tần suất 1,04. Adset HN thực chất chỉ nhắm bán kính 3 dặm quanh Thái Hà nên chỉ nhận 3% ngân sách. Camp này chạy song song Reach_KickSale_0412 với cùng tệp HCM/HN.

- **Đã tạo trên Meta (05/12, trạng thái PAUSED)**: camp "Apple - iPhone Mới_Reach_iPhone18_Linh_0512" (id 120254081168750613), dup từ camp _0312.
  - CBO 200k/ngày. Có 6 adset = 3 khu vực (HCM / HN / MT) × 2 tệp (LAL / ReMKT). Mỗi adset có 2 ad (Image_Page + Video_Dark), tổng 12 ad.
  - Target bán kính 6km quanh cửa hàng: HCM 32 cửa hàng (gồm các cửa hàng Bình Dương), HN 1 (Thái Hà), MT 10 (miền Tây + Biên Hòa, Tây Ninh). Bỏ cửa hàng Đà Nẵng.
  - Tệp LAL dùng "Lookalike (2%) - iPhone >25Tr" (nguồn CRM), vì pixel Purchase chỉ gửi value/currency nên không tách được sản phẩm. Tệp ReMKT dùng "Traffic iPhone (45D)". Loại trừ thêm "Purchase pixel 90D".
  - Không copy được ad vì creative gốc dùng "standard enhancements" (đã khai tử) → tạo ad mới dùng lại creative_id. Gọi API dồn dập dễ bị giới hạn (code 17).
  - Danh sách cửa hàng ở `data/ddv-stores-20261205.csv`, log ID ở `data/meta-camp-reach-iphone18-0512.json`.
  - Cập nhật 05/12 theo yêu cầu: camp _0512 đã **BẬT** với CBO 400k/ngày, 6 adset và 6 ad ảnh đang chạy. 6 ad video vẫn lỗi (app ở chế độ development) nên chưa chạy. Camp cũ _0312 đã **TẮT**.

- **05/12 – làm lại (dup nhầm camp):** user báo camp nguồn đúng là **Reach_KickSale_Linh_0412**, không phải _0312.
  - Đã trả về như cũ: _0312 bật lại 200k; _0512 (id 120254081168750613) tắt hết, để nguyên.
- **Camp mới "Apple - iPhone Mới_Reach_KickSale_Linh_0512"** (id 120254081281960613, tạo 05/12):
  - Nhân bản KickSale_0412 trên giao diện Ads Manager, bỏ các đề xuất Advantage+.
  - CBO 400k/ngày, Reach, tần suất tối đa 2 lần/7 ngày.
  - 6 adset × 4 ad giữ nguyên post của KickSale. HN dùng bộ ad HN, HCM/MT dùng bộ ad HCM.
  - Targeting đặt qua API vì giao diện không nhận tọa độ, bán kính chỉ có 1/5/8/16 km:
    - Ghim quanh cửa hàng: HCM 5km, 34 điểm (gồm các cửa hàng MĐ ở Biên Hòa, Bình Dương, Tây Ninh 572 CMT8); HN 5km, chỉ Thái Hà; MT (Miền Tây, tên "DDV MT") 7km, 8 điểm. Bỏ Đà Nẵng.
    - Tệp LAL: Lookalike 2% iPhone >25Tr + lớp iOS. Tệp ReMKT: Traffic iPhone 45D.
    - Loại trừ: Traffic Samsung 60D, Traffic máy cũ 30D, 13.11 Spam CRM, Purchase pixel 90D. Tuổi 20–55, tắt Advantage audience.
  - Đã **BẬT** camp _0512 và **TẮT** KickSale_0412 (ngày 05/12).
  - Cập nhật 05/12, user tự chỉnh trên Ads Manager:
    - Reach_KickSale_0512 vẫn bật, budget đổi thành 500k.
    - Reach_iPhone18_0512 bật lại (200k), Reach_iPhone18_0312 đã tắt.
  - Nhóm cửa hàng theo tiền tố tên ("DDV MT"/"DDV HN"/"DDV ĐN"), không theo tỉnh.
- **Camp "Apple - iPhone Mới_Traffic_KickSale_ReMKT_Linh_0512"** (id 120254081454950613, tạo 05/12 qua API, **BẬT**, ngân sách nâng lên **500k/ngày** theo yêu cầu):
  - OUTCOME_TRAFFIC, đích Messenger, tối ưu link click, ngân sách tạm 200k/ngày. Các post đều có CTA "Nhắn tin" nên không dẫn về web được.
  - 1 adset nhắm toàn VN, tuổi 20–55. Tệp mới tạo:
    - "Traffic iPhone 17 Pro Max (30D)" (id 120254081452890613): pixel 700915420437543, URL chứa iphone-17-pro-max.
    - "Engage post/ads (60D)" (id 120254081454520613): tương tác post/ads của page.
  - Loại trừ Purchase pixel 90D và 13.11 Spam CRM.
  - 5 ad dùng lại post của KickSale_0412: 1654984153335197, 1655774419922837, 1655940029906276, 1655997156567230, 1655997149900564 (dark).

### ⚠️ Việc bảo mật nên làm
Client secret, refresh token Google và Facebook system user token đã bị dán vào chat. Khi tiện nên **tạo lại (rotate)** các khóa này rồi cập nhật vào `.env`.

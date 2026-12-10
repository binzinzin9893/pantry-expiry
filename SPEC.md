# Đặc tả MVP — Pantry Expiry

- **Trạng thái:** Đặc tả đã được anh Thông duyệt; code MVP (5 lát cắt) đã triển khai xong ngày 10/12/2026 — xem Mục 14. Các quyết định ở Mục 12 vẫn mở, chờ chốt trước phát hành.
- **Ngày soạn:** 10/12/2026.
- **Nền tảng:** Flutter, một nền mã cho iOS và Android; ưu tiên trải nghiệm và phát hành iOS trước.
- **Vai trò trong danh mục:** App đầu tiên để kiểm chứng khung app dùng chung, paywall, quy trình QA và đường ống phát hành của đội.
- **Nguồn thị trường chính:** `~/workspace/app-market-research/ngach-app-pho-rong-2026-12-10.md`, mục “Ý tưởng 2 — Pantry Expiry”. Mọi nhận định thị trường trong đặc tả này đều lấy từ báo cáo đó; các mục ghi “đề xuất” là quyết định sản phẩm của đội, không phải dữ kiện thị trường.

---

## 1. Làm cái gì, vì sao

### 1.1. Vấn đề

Người phụ trách mua sắm và nấu ăn thường không nhớ:

- món nào trong tủ lạnh sắp hết hạn;
- đồ trong tủ đông đã lưu bao lâu;
- món nào đã có ở nhà, dẫn tới mua trùng;
- món nào cần dùng trước để tránh bỏ đi.

Rào cản lớn nhất của nhóm app này là **ma sát nhập liệu**. Nếu thêm một món quá chậm, người dùng sẽ bỏ sau lần đi chợ đầu tiên. Vì vậy Pantry Expiry phải thắng bằng tốc độ nhập và độ tin cậy của danh sách “dùng trước”, không phải bằng số lượng tính năng.

### 1.2. Giải pháp MVP

Một app offline 100%, không cần tài khoản, cho phép:

1. thêm món thật nhanh bằng tay, không phụ thuộc barcode;
2. xem danh sách theo thứ tự sắp hết hạn trên ba khu vực: tủ lạnh, tủ đông, tủ khô;
3. nhận nhắc trước khi món hết hạn;
4. đánh dấu đã dùng/hết/bỏ đi và sinh danh sách mua sắm từ các món cần bổ sung.

### 1.3. Bằng chứng nhu cầu và khoảng trống

Theo báo cáo ngách của đội:

- UNEP/WRAP ước tính năm 2022 thế giới lãng phí **1,05 tỷ tấn thực phẩm**; hộ gia đình chiếm **631 triệu tấn, tương đương 60%**, bình quân **79 kg/người/năm**. Số liệu này chứng minh quy mô vấn đề, không tự chứng minh người dùng sẽ trả tiền.
- **BEEP** bán Premium ở mức **7,99 USD/tháng hoặc 59,99 USD/năm**, nhưng luồng chính dựa vào barcode, hạn dùng vẫn phải nhập tay, cần tài khoản và dữ liệu đặt trên máy chủ. Đây là khoảng trống cho một app rẻ hơn, nhập nhanh hơn, offline và không bắt buộc tài khoản.
- **NoWaste** có Pro khoảng **6,99 USD/năm hoặc 29,99 USD trọn đời** theo các trang so sánh được báo cáo trích dẫn; bản miễn phí bị giới hạn danh sách/số món. App có nhiều tính năng nhưng phức tạp hơn.
- Báo cáo chấm Pantry Expiry **83/100** và ước tính MVP **2–3 tuần đội** khi đã có khung chung. Vì đây là app đầu tiên và khung chung đang được xây cùng lúc, kế hoạch nội bộ phải cộng thêm khoảng **2–3 tuần** cho phần khung theo chính ghi chú của báo cáo.

---

## 2. Người dùng đích

### 2.1. Người dùng chính

- Người dùng iPhone phụ trách mua sắm/nấu ăn cho gia đình.
- Gia đình có tủ đông hoặc thói quen mua đồ tích trữ.
- Người sống chung nhà, gia đình đông thành viên, người muốn giảm mua trùng và bỏ phí thực phẩm.
- Thị trường đầu: Việt Nam và người dùng quốc tế dùng tiếng Anh.

### 2.2. Người dùng phụ

- Chủ homestay nhỏ hoặc bếp gia đình bán nhỏ lẻ có nhu cầu kiểm soát tồn kho đơn giản.
- Người dùng Android có cùng nhu cầu; Android dùng chung nền mã nhưng thông điệp phát hành và tối ưu doanh thu ưu tiên sau iOS.

### 2.3. Không phục vụ trong MVP

- Nhà hàng, siêu thị, kho thương mại cần kiểm kê chuyên nghiệp.
- Người dùng cần đồng bộ nhiều thiết bị hoặc nhiều thành viên theo thời gian thực.
- Người dùng cần kết luận an toàn thực phẩm thay cho hạn in trên bao bì và kiểm tra thực tế.

---

## 3. Nguyên tắc sản phẩm

1. **Nhập nhanh trước, đầy đủ sau.** Tên, khu vực và hạn dùng là đủ để lưu; các trường còn lại có mặc định hoặc bổ sung sau.
2. **Không phụ thuộc barcode.** Barcode không nằm trong luồng chính và không được làm MVP phụ thuộc cơ sở dữ liệu của bên thứ ba.
3. **Offline là mặc định.** Mọi luồng lõi hoạt động khi không có mạng và không cần tài khoản.
4. **Cảnh báo cơ bản không bị khóa tiền.** Nhắc hết hạn là giá trị lõi và yếu tố tin cậy; không đặt sau quảng cáo hoặc paywall.
5. **Không hứa hẹn an toàn thực phẩm.** Thời hạn gợi ý chỉ là ước tính có thể sửa; hạn trên bao bì và tình trạng thực tế của thực phẩm luôn có ưu tiên cao hơn.
6. **Đo trước khi mở rộng.** Không thêm đồng bộ mây, chia sẻ gia đình hoặc tính năng xã hội trước khi số liệu MVP chứng minh vòng lặp nhập liệu–nhắc–dùng có hiệu quả.

---

## 4. Phạm vi MVP

### 4.1. VÀO phạm vi

#### A. Quản lý món

- Thêm, sửa, xóa món.
- Ba khu vực cố định: `fridge` (tủ lạnh), `freezer` (tủ đông), `dryPantry` (tủ khô).
- Trường bắt buộc: tên, khu vực, ngày hết hạn.
- Trường có mặc định/tùy chọn: số lượng, đơn vị, ngày mua, ngày mở, ghi chú, ảnh lưu cục bộ.
- Mẫu món phổ biến do đội tự biên soạn để chọn nhanh, đặc biệt là thực phẩm và cách chia túi phổ biến tại Việt Nam.
- Trạng thái món: đang lưu, đã dùng hết, đã bỏ đi.

#### B. Danh sách theo hạn

- Màn hình chính mặc định là “Dùng trước”, sắp xếp tăng dần theo ngày hết hạn.
- Lọc theo khu vực và tìm kiếm theo tên.
- Mức cảnh báo:
  - **Đã hết hạn:** số ngày còn lại `< 0`.
  - **Nguy cấp:** `0–3` ngày.
  - **Cảnh báo:** `4–7` ngày.
  - **An toàn:** `> 7` ngày.
- Hiển thị rõ “còn X ngày”, “hết hạn hôm nay” hoặc “đã quá hạn X ngày”.

#### C. Nhắc hạn

- Nhắc mặc định trước **7, 3 và 1 ngày** cho mỗi món đang lưu.
- Chỉ tạo nhắc ở thời điểm còn trong tương lai.
- Hủy/đặt lại nhắc khi sửa ngày, xóa món hoặc đánh dấu đã dùng/bỏ đi.
- Người dùng có thể tắt nhắc cho từng món hoặc toàn app.

#### D. Gợi ý thời hạn bảo quản

- Khi chọn mẫu món, app có thể gợi ý số ngày bảo quản theo khu vực.
- Gợi ý luôn hiển thị là **ước tính** và cho phép sửa trước khi lưu.
- Không dùng câu chữ khẳng định món còn an toàn sau ngày gợi ý.

#### E. Danh sách mua sắm

- Khi món được đánh dấu đã dùng hết, người dùng có thể thêm lại vào danh sách mua sắm trong cùng một thao tác xác nhận.
- Danh sách mua sắm cho phép đánh dấu đã mua và chuyển món đã mua thành món tồn kho mới.

#### F. Offline và riêng tư

- Không tài khoản, không máy chủ bắt buộc, không đồng bộ ở MVP.
- Dữ liệu tồn kho và ảnh chỉ lưu trên thiết bị.
- Sự kiện analytics, nếu bật ở bản phát hành, không chứa tên món, ghi chú hoặc nội dung ảnh của người dùng.

#### G. Khung thương mại

- Có paywall và lớp entitlement theo kiến trúc khung chung.
- Bản MVP nội bộ chưa nối thanh toán thật; tiêu chí chia Free/Pro ở Mục 8 là đề xuất để chốt trước khi phát hành.

### 4.2. NGOÀI phạm vi MVP

- Đồng bộ mây và sao lưu tự động qua máy chủ.
- Chia sẻ gia đình, nhiều hộ dùng chung và phân quyền thành viên.
- Quét barcode, tra cứu cơ sở dữ liệu barcode, quét hóa đơn/OCR.
- Gợi ý công thức nấu ăn.
- Báo cáo tiền lãng phí nâng cao.
- Nhiều hộ gia đình, nhãn in và mẫu nhãn.
- Xuất/nhập CSV hoặc QR.
- Widget, Apple Watch/Android Wear và trợ lý giọng nói.
- Cộng đồng, bảng xếp hạng, yếu tố xã hội.

Các mục ngoài phạm vi chỉ được xét lại sau khi MVP đạt cổng đo ở Mục 10 hoặc có quyết định riêng của anh Thông.

---

## 5. Luồng người dùng chính

### 5.1. Lần đầu mở app

1. Người dùng thấy giá trị chính trong tối đa hai màn hình giới thiệu.
2. App mời thêm món đầu tiên ngay; người dùng có thể bỏ qua giới thiệu.
3. Quyền thông báo được xin theo ngữ cảnh khi người dùng lưu món đầu tiên, không xin ngay khi vừa mở app.

### 5.2. Thêm món nhanh

1. Từ màn hình chính, mở form thêm món.
2. Nhập tên hoặc chọn mẫu món.
3. Khu vực được chọn theo lần dùng gần nhất hoặc mẫu món; ngày hết hạn được gợi ý nhưng phải nhìn thấy và sửa được.
4. Số lượng mặc định là 1.
5. Lưu. Món xuất hiện trong danh sách “Dùng trước” và nhắc được đặt nếu còn mốc nhắc trong tương lai.

### 5.3. Dùng trước và xử lý món

1. Người dùng mở danh sách, thấy món quá hạn/nguy cấp trước.
2. Mở chi tiết để sửa số lượng, ghi chú hoặc ngày.
3. Khi dùng hết, chọn “Đã dùng hết”; app hỏi có đưa vào danh sách mua sắm không.
4. Khi món không còn dùng được, chọn “Đã bỏ đi”; nhắc của món bị hủy.

### 5.4. Mua sắm lại

1. Người dùng mở danh sách mua sắm.
2. Đánh dấu món đã mua.
3. App đề xuất tạo lại món tồn kho với khu vực và số lượng gần nhất; người dùng xác nhận/sửa ngày hết hạn.

---

## 6. Các màn hình MVP

| Màn hình | Nội dung bắt buộc | Hành động chính |
|---|---|---|
| Onboarding | Giá trị chính, minh họa 3 khu vực, nút thêm món đầu tiên/bỏ qua | Bắt đầu, bỏ qua |
| Dùng trước / Danh sách tồn kho | Danh sách sắp xếp theo hạn, chip mức cảnh báo, tìm kiếm, lọc khu vực | Thêm món, mở chi tiết |
| Thêm/Sửa món | Tên, mẫu món, khu vực, hạn dùng, số lượng/đơn vị, ngày mua/mở, ảnh, ghi chú, bật/tắt nhắc | Lưu, hủy |
| Chi tiết món | Toàn bộ thông tin, số ngày còn lại, lịch sử sửa tối thiểu | Sửa, đã dùng hết, đã bỏ đi, xóa |
| Danh sách mua sắm | Món cần mua, trạng thái đã mua | Thêm tay, đánh dấu đã mua, tạo lại tồn kho |
| Cài đặt | Giờ nhắc mặc định, bật/tắt nhắc, ngôn ngữ, dữ liệu cục bộ | Đổi cài đặt, xóa toàn bộ dữ liệu |
| Paywall | Giá trị Pro, giá, điều khoản, khôi phục giao dịch khi đã nối store | Đăng ký, khôi phục, đóng |

---

## 7. Mô hình dữ liệu

### 7.1. `FoodItem`

| Trường | Kiểu | Bắt buộc | Ghi chú |
|---|---|---:|---|
| `id` | String/UUID | Có | Khóa ổn định cho dữ liệu và notification |
| `name` | String | Có | Tên do người dùng nhập hoặc từ mẫu |
| `zone` | Enum | Có | `fridge`, `freezer`, `dryPantry` |
| `expiryDate` | Date (ngày) | Có | Chuẩn hóa theo ngày, bỏ giờ khi tính cảnh báo |
| `quantity` | Decimal | Có | Mặc định 1, phải lớn hơn 0 khi đang lưu |
| `unit` | String/Enum | Không | Ví dụ hộp, túi, kg, quả; có giá trị mặc định |
| `purchaseDate` | Date | Không | Ngày mua |
| `openedDate` | Date | Không | Ngày mở bao bì |
| `photoLocalPath` | String | Không | Chỉ đường dẫn/tham chiếu file trên thiết bị |
| `note` | String | Không | Ghi chú tự do |
| `state` | Enum | Có | `active`, `usedUp`, `discarded` |
| `reminderOffsetsDays` | List<int> | Có | Mặc định `[7, 3, 1]` |
| `remindersEnabled` | Bool | Có | Mặc định `true` |
| `createdAt` | DateTime | Có | Thời điểm tạo |
| `updatedAt` | DateTime | Có | Thời điểm sửa gần nhất |

### 7.2. `ShoppingItem`

| Trường | Kiểu | Bắt buộc | Ghi chú |
|---|---|---:|---|
| `id` | String/UUID | Có | Khóa ổn định |
| `name` | String | Có | Tên món cần mua |
| `quantity` | Decimal | Không | Số lượng dự kiến |
| `unit` | String/Enum | Không | Đơn vị |
| `sourceFoodItemId` | String | Không | Món tồn kho đã dùng hết sinh ra dòng này |
| `isPurchased` | Bool | Có | Mặc định `false` |
| `createdAt` | DateTime | Có | Thời điểm tạo |

### 7.3. Quy tắc dữ liệu

- Tính số ngày còn lại bằng hiệu hai **ngày lịch**, không dùng chênh lệch giờ.
- Danh sách mặc định sắp xếp theo `expiryDate` tăng dần; món cùng ngày sắp xếp theo `createdAt`.
- Xóa món là thao tác có xác nhận; đánh dấu đã dùng/bỏ đi không đồng nghĩa xóa dữ liệu ngay.
- Bản scaffold hiện tại có `FoodItem` tối thiểu và `LocalStore` dạng JSON/in-memory. Trước MVP phát hành, lớp lưu trữ phải có adapter bền trên thiết bị và migration theo phiên bản schema.

---

## 8. Chia Free / Pro — đề xuất

### 8.1. Free

- 1 hộ gia đình.
- Đủ 3 khu vực lưu trữ.
- Tối đa **50 món đang lưu** — con số đề xuất, cần chốt.
- Thêm/sửa/xóa, tìm kiếm, lọc và danh sách “Dùng trước”.
- Nhắc cơ bản trước 7/3/1 ngày.
- Danh sách mua sắm cơ bản.
- Không quảng cáo chen vào luồng nhập liệu hoặc cảnh báo.

### 8.2. Pro

- Không giới hạn số món đang lưu.
- Nhiều hộ gia đình.
- Báo cáo ước tính số món/tiền đã tránh lãng phí và đã bỏ đi.
- Mẫu nhãn in và nhãn tùy biến.
- Xuất/nhập dữ liệu.
- Mẫu món nâng cao và lịch nhắc tùy biến sâu hơn.
- Các năng lực khung chung khác chỉ mở khi đã có trong sản phẩm thật; không quảng cáo tính năng chưa làm.

### 8.3. Giá đề xuất từ báo cáo ngách

- Việt Nam: **19.000đ/tháng hoặc 149.000đ/năm**.
- Toàn cầu: **3,99 USD/tháng hoặc 19,99 USD/năm**.
- Nên thử trial cho gói năm trong khoảng **14–30 ngày** sau khi người dùng đã thêm được món đầu tiên, thay vì bật trial trước khi thấy giá trị.

Giá và giới hạn Free là **đề xuất**, chưa phải quyết định cuối; xem Mục 12.

---

## 9. Yêu cầu phi chức năng

- **Offline:** 100% luồng lõi không cần mạng.
- **Hiệu năng:** danh sách 500 món vẫn cuộn và tìm kiếm phản hồi được; mục tiêu nội bộ là kết quả tìm kiếm hiển thị dưới 300 ms trên thiết bị kiểm thử đã chọn.
- **Độ tin cậy:** dữ liệu không mất sau khi app bị hệ điều hành đóng hoặc máy khởi động lại.
- **Khả dụng:** thao tác thêm món chỉ có 3 trường bắt buộc; hỗ trợ cỡ chữ hệ thống mà không che nút lưu.
- **Ngôn ngữ:** giao diện Việt/Anh ngay trong khung phát hành đầu.
- **Riêng tư:** không thu thập tên món, ghi chú hoặc ảnh vào analytics.
- **Tương thích:** tuân thủ target SDK và chính sách App Store/Google Play tại tuần nộp app; kiểm tra lại listing và giá đối thủ tại tuần nộp vì số liệu đối thủ có thể thay đổi.

---

## 10. Tiêu chí nghiệm thu đo được

### 10.1. Nghiệm thu chức năng trước phát hành

1. **Thêm món nhanh**
   - Form chỉ yêu cầu tên, khu vực và ngày hết hạn; số lượng mặc định 1.
   - Trong kiểm thử người dùng nội bộ, thời gian trung vị để thêm một món sau lần dùng thứ ba phải **dưới 10 giây**, không tính thời gian gõ tên dài bất thường.
   - Không có bước barcode trong luồng thêm món.

2. **Tính hạn và cảnh báo**
   - Bộ test tự động phủ các biên: quá hạn 1 ngày, hôm nay, 1 ngày, 3 ngày, 4 ngày, 7 ngày và 8 ngày.
   - Kết quả phải khớp tuyệt đối với quy tắc ở Mục 4.1.B.
   - Đổi múi giờ/thời gian trong ngày không làm thay đổi mức cảnh báo của cùng một ngày lịch.

3. **Danh sách**
   - Với bộ dữ liệu kiểm thử 500 món, danh sách mặc định sắp xếp đúng theo ngày hết hạn tăng dần.
   - Tìm kiếm và lọc khu vực cho kết quả đúng với dữ liệu kiểm thử.

4. **Nhắc hạn**
   - Mỗi món đang lưu có nhắc bật phải có đúng các nhắc 7/3/1 ngày còn nằm trong tương lai.
   - Sửa ngày hết hạn đặt lại nhắc; xóa/đã dùng/đã bỏ đi hủy toàn bộ nhắc của món.
   - Tắt nhắc cho món thì không còn nhắc nào của món đó được tạo.

5. **Offline và bền dữ liệu**
   - Bật chế độ máy bay: thêm, sửa, xóa, tìm kiếm, đánh dấu trạng thái và danh sách mua sắm vẫn hoạt động.
   - Đóng app bằng hệ điều hành rồi mở lại: 100% món và trạng thái mua sắm trong bộ dữ liệu kiểm thử vẫn còn.

6. **Chất lượng kỹ thuật**
   - `flutter analyze` không có issue.
   - Toàn bộ unit/widget test đạt; các luồng lõi có test tự động cho tính hạn, lưu/đọc dữ liệu và trạng thái rỗng.
   - Không có crash trong vòng kiểm thử nội bộ trên danh sách thiết bị đã chọn trước khi nộp.

### 10.2. Cổng đo sau phát hành

Các ngưỡng sau lấy từ đề xuất vận hành trong báo cáo ngách:

- Ít nhất **40%** người cài thêm từ **5 món** trong phiên đầu.
- Ít nhất **25%** người đã nhập món quay lại sau một thông báo hoặc sau 7 ngày.
- Nếu người dùng trung bình nhập dưới **3 món** và D7 dưới **5%** sau hai vòng sửa onboarding, dừng mở rộng tính năng và đánh giá lại ngách/sản phẩm.

---

## 11. Rủi ro và cách giảm

| Rủi ro | Tác động | Giảm thiểu trong MVP |
|---|---|---|
| Nhập liệu quá chậm | Người dùng bỏ sau lần đi chợ đầu | 3 trường bắt buộc, mẫu món, mặc định thông minh, đo thời gian thêm món |
| Hạn gợi ý bị hiểu là cam kết an toàn | Mất niềm tin/rủi ro nội dung | Ghi “ước tính”, cho sửa, ưu tiên hạn trên bao bì và kiểm tra thực tế |
| Người dùng chỉ mở app theo đợt mua sắm | Giữ chân thấp | Danh sách “dùng trước”, nhắc đúng lúc, danh sách mua sắm |
| Paywall quá sớm | Giảm activation và rating | Free đủ rộng để tạo thói quen; cảnh báo cơ bản không khóa |
| Đối thủ thay đổi giá/tính năng | Khoảng trống bị thu hẹp | Kiểm tra listing chính thức tại tuần nộp app |

---

## 12. Điểm cần anh Thông quyết

### Bắt buộc trước khi chốt MVP phát hành

1. **Tên app chính thức trên kho:** giữ `Pantry Expiry` hay chọn tên tiếng Việt/song ngữ khác?
2. **Giá Pro:** dùng đề xuất Việt Nam 19.000đ/tháng hoặc 149.000đ/năm và toàn cầu 3,99 USD/tháng hoặc 19,99 USD/năm, hay chọn mức khác?
3. **Icon và hướng nhận diện:** chọn phong cách icon (tủ lạnh/thực phẩm, đồng hồ hạn dùng, hay biểu tượng tối giản) và màu chủ đạo.

### Cần chốt trong quá trình làm MVP

4. Giới hạn Free có dùng mức 50 món đang lưu không?
5. Trial gói năm dùng 14 ngày, 30 ngày hay không trial ở vòng đầu?
6. Giờ nhắc mặc định trong ngày và có cho chọn nhiều giờ nhắc không?
7. Ảnh món có bắt buộc nằm trong MVP hay lùi sang bản sau để giảm phạm vi?

---

## 13. Mốc triển khai đề xuất

1. **Khung bền dữ liệu:** adapter lưu trữ trên thiết bị, schema và migration.
2. **Luồng lõi:** CRUD món, mẫu món, danh sách theo hạn, tìm kiếm/lọc.
3. **Nhắc và mua sắm:** notification adapter, trạng thái món, shopping list.
4. **Thương mại và phát hành:** paywall/store billing, song ngữ, trang kho, QA gate.
5. **Đo và quyết định:** phát hành theo kế hoạch tài khoản/tester đã chốt; đánh giá bằng cổng đo ở Mục 10.2.

---

## 14. Trạng thái triển khai (cập nhật 10/12/2026)

Đã triển khai và có test tự động (58 test, `flutter analyze` sạch):

- **Mốc 1 — Khung bền dữ liệu:** XONG ở mức MVP. `FileLocalStore` ghi JSON theo key vào thư mục documents của app (ghi nguyên tử temp + rename); dữ liệu sống sót qua khởi động lại, có test mô phỏng restart trên đĩa thật. Migration theo phiên bản schema CHƯA làm — hiện mỗi kho dữ liệu có hậu tố phiên bản trong key (`pantry.items.v1`, `pantry.shopping.v1`, `core.entitlements.v1`), đổi schema sẽ tăng phiên bản key.
- **Mốc 2 — Luồng lõi:** XONG phần CRUD + mẫu món + danh sách theo hạn. Form thêm/sửa đủ trường bắt buộc của Mục 7.1; mẫu món 40 món trong file dữ liệu `assets/templates/food_templates.json` (hạn gợi ý ghi rõ là ước tính, sửa được); vuốt xóa có Hoàn tác thật. CHƯA làm: tìm kiếm/lọc trên UI, màn hình chi tiết món, ảnh món.
- **Mốc 3 — Nhắc và mua sắm:** XONG ở mức code. Nhắc 7/3/1 ngày lúc 09:00 qua `flutter_local_notifications`, lịch được suy lại toàn bộ sau mỗi thay đổi dữ liệu và hủy đúng theo key đã lưu; danh sách mua sắm có thêm tay, gợi ý từ món đã dùng hết/đã hết hạn, đánh dấu đã mua, xóa. CHƯA kiểm chứng trên máy thật (sandbox không có thiết bị) — danh sách mục cần kiểm ở README, mục "Not yet verified on a real device".
- **Mốc 4 — Thương mại và phát hành:** MỘT PHẦN. Cổng Free/Pro chạy cục bộ: Free tối đa 50 món đang lưu (đúng đề xuất Mục 8.1), chạm giới hạn hiện paywall; cờ Pro lưu cục bộ để kiểm thử luồng, paywall có nút mở khóa ghi rõ "testing only". CHƯA nối thanh toán store (chờ tài khoản lập trình viên), CHƯA song ngữ UI (hiện tiếng Anh, mẫu món tiếng Việt), CHƯA trang kho/QA gate.
- **Mốc 5 — Đo và quyết định:** CHƯA bắt đầu; chờ phát hành.

Các quyết định ở Mục 12 giữ nguyên trạng thái mở; các mặc định đã áp trong code đợt này: giới hạn Free 50 món (điểm 4 — theo đề xuất), giờ nhắc 09:00 (điểm 6), ảnh món lùi sang sau MVP (điểm 7).

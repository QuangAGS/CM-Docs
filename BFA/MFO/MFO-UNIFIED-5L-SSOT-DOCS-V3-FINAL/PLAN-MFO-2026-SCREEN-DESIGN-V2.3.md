# Thiết kế Chuỗi Màn hình Hợp nhất MFO (Single 5L Pipeline & Adaptive Two-Gate UI) — Phiên bản 2.3 (Final Frozen)

**Mã tài liệu:** `PLAN-MFO-2026-SCREEN-DESIGN-V2.3`  
**Ngày đóng băng (Freeze Date):** 2026-11-29  
**Phiên bản:** 2.3 (Thay thế V2.2 — Đóng băng giao diện Single 5L Pipeline, xóa bỏ màn hình Small Tree độc lập)  
**Trạng thái tài liệu:** **FINAL FROZEN** — Chuẩn UI/UX, Frontend (`gia-pha-frontend`), Backend & QA  
**Tiêu chuẩn áp dụng:** ISO/IEC/IEEE 29148, WCAG 2.1 AA (Mobile-First & Elder Accessibility)  

---

## Mục lục & Chỉ mục Tra cứu (Document Index)

* **0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)**
* **1. Bối cảnh & Nguyên tắc Thiết kế Giao diện Single 5L Pipeline**
  * 1.1 Loại bỏ Platform Cây nhỏ độc lập — Hợp nhất về `/op/mfo/plan`
  * 1.2 Trải nghiệm Adaptive Two-Gate trên cùng một Màn hình Biên tập
* **2. Chi tiết Các Màn hình & Phác thảo Bố cục (Wireframes)**
  * 2.1 Màn hình 1A: Adaptive 5L Builder (`/op/mfo/plan` & `/op/mfo/plans/:id/work`)
  * 2.2 Màn hình 1B: Thẩm định Cửa 1 (`AdminMfoPlanPage` — Chỉ xem Khung Ý đồ & Đề xuất Neo)
  * 2.3 Màn hình 2: Phê duyệt Cửa 2 (`AdminMfoResultApproval` — Kiểm tra 100% Nút, Cờ Reuse EM & Gắn Neo)
  * 2.4 Màn hình 3: Cấp quyền `UNANCHORED_GRANT` trên Hồ sơ Thành viên
  * 2.5 Màn hình 4: Rà soát & Hợp nhất Hồ sơ trùng (`EntityResolutionWizardPage`)
  * 2.6 Màn hình 5: Tra cứu Phả đồ & `CanonicalRedirectBanner`
* **3. Mobile-First Doctrine, Collapsible Card & Elder Support Standards**
* **4. Từ điển Nhãn Hiển thị UI (Elder-Friendly Copywriting Dictionary)**
* **5. Ma trận Ánh xạ Màn hình ↔ Route ↔ Component ↔ API (SSOT)**
* **6. Rủi ro & Quy ước Triển khai (Risks & Implementation Conventions)**

---

## 0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)

* **Adaptive 5L Builder (`OpMfoPlanPage` / `OpMfoWorkbenchPage`):** Công cụ biên tập phả đồ 5 đời (`Line 0` $\rightarrow$ `Line 4`) duy nhất của hệ thống. Cho phép EU vẽ khung quan hệ và tùy chọn điền luôn chi tiết thành viên ngay từ đầu hoặc bổ sung sau khi Cửa 1 duyệt khung.
* **`Line 0` Selector:** Khu vực duy nhất cho phép chọn người gốc trên Sổ Họ (`ANCHORED_5L`) hoặc đánh dấu `Cần xác định` (`UNANCHORED_5L_LOT` — chỉ hiển thị khi user có `UNANCHORED_GRANT` hoặc đang ở `NEW_CLAN_SETUP`).
* **`SKELETON_NODE`:** Nút quan hệ chưa nhập đủ thông tin định danh cá nhân (Họ tên, Giới tính, Tình trạng sống/mất).
* **`Member Reuse Alert`:** Thẻ cảnh báo đối chiếu Sổ Họ bật lên ngay khi EU gõ tên thành viên, cho phép bấm tái sử dụng `EM` có sẵn trên Sổ Họ và gắn cờ báo Admin tại Cửa 2.
* **`No Toast Policy`:** Cấm dùng toast tự tắt cho thông báo trọng yếu; bắt buộc dùng `ElderAlertOverlay` (chiếm ~3/4 màn hình, làm mờ nền sau, có nút `[Nghe]` và `[Đã hiểu]`) hoặc `InlineNoticeBanner`.

---

## 1. Bối cảnh & Nguyên tắc Thiết kế Giao diện Single 5L Pipeline

### 1.1 Loại bỏ Platform Cây nhỏ độc lập — Hợp nhất về `/op/mfo/plan`
* Toàn bộ màn hình tạo/sửa cây nhỏ riêng lẻ trước đây được quy về **một luồng giao diện 5L thống nhất**.
* Tuyến `/op/mfo/small-trees` và `/op/small-trees` được giữ lại dưới dạng **tuyến điều hướng tương thích ngược (`Redirect`)** dẫn thẳng sang `/op/mfo/plan` để không làm gãy bất kỳ nút bấm hoặc liên kết cũ nào.

### 1.2 Trải nghiệm Adaptive Two-Gate trên cùng một Màn hình Biên tập
* Trên mỗi thẻ nút của khung 5L (`Line 1..4`), EU thấy rõ 2 phần:
  1. **Quan hệ hình học** (bắt buộc để trình Cửa 1).
  2. **Thông tin cá nhân** (có thể điền luôn ngay từ đầu hoặc để trống ở Cửa 1 và điền sau khi Cửa 1 duyệt khung).
* Nếu EU đã điền đủ 100% thông tin ngay từ đầu, nút hành động ở đáy hiển thị rõ: **`[Trình duyệt (Tự động chuyển Cửa 2 sau khi Cửa 1 duyệt khung)]`**.
* Nếu EU chỉ mới vẽ khung quan hệ, nút ở đáy hiển thị: **`[Trình duyệt Khung ý đồ (Cửa 1)]`**.

---

## 2. Chi tiết Các Màn hình & Phác thảo Bố cục (Wireframes)

### 2.1 Màn hình 1A: Adaptive 5L Builder (`/op/mfo/plan` & `/op/mfo/plans/:id/work`)
```text
+-------------------------------------------------------+
| [< Cổng tác nghiệp]  LẬP KHUNG PHẢ ĐỒ 5 ĐỜI   [Nghe] |
+-------------------------------------------------------+
| +---------------------------------------------------+ |
| | 1. Điểm khởi đầu (Line 0 - Nút đỉnh)          [^] | |  <-- Collapsible Card
| | (•) Chọn từ Sổ Họ: [Cụ Nguyễn Văn A - Đời 3]      | |
| | ( ) Cần xác định điểm nối (Lô 5L chưa gắn neo)    | |  <-- Chỉ hiện khi có Grant
| |                                                   | |
| | [Nếu chọn Cần xác định - Cảnh báo Lô chưa neo]:   | |
| | (!) Lô 5L này chưa gắn điểm neo trên Cây Chính.   | |
| |     Sau khi Cửa 2 gắn neo, bạn mới gối đầu tiếp.  | |
| | Tên gợi nhớ lô (*): [Nhánh Cụ Lê Văn X          ] | |
| | Nguồn sử liệu (*):  [Gia phả chi Ất năm 1998    ] | |
| +---------------------------------------------------+ |
| +---------------------------------------------------+ |
| | 2. Các đời đi xuống (Line 1 -> Line 4)        [^] | |  <-- Collapsible Card
| |  • Nút 1 (Line 1 - Con thứ 1): Ông Nguyễn Văn B   | |
| |    [✓ Đã điền đủ thông tin]          [Sửa] [Xóa]  | |
| |  • Nút 2 (Line 2 - Cháu nội): [Khung chưa điền]   | |
| |    [ + Điền thông tin / Chọn từ Sổ Họ ]    [Xóa]  | |
| |                                                   | |
| |  [ + Thêm con đời dưới ]  [ + Thêm vợ/chồng ]     | |
| +---------------------------------------------------+ |
| (Vùng đệm đáy pb-28)                                  |
+-------------------------------------------------------+
| Sticky Bottom Bar:                                    |
| [ Lưu nháp ]     [ Trình duyệt Khung (Cửa 1) -> ]     |
+-------------------------------------------------------+
```

### 2.2 Màn hình 1B: Thẩm định Cửa 1 (`AdminMfoPlanPage` — Chỉ xem Khung Ý đồ)
```text
+-------------------------------------------------------+
| [< Hàng đợi duyệt]  CỬA 1: THẨM ĐỊNH KHUNG 5L [Nghe] |
+-------------------------------------------------------+
| [i] Vai trò Cửa 1: Chỉ thẩm định cấu trúc quan hệ &  |
|     điểm neo Line 0 (Không bắt buộc duyệt chi tiết).  |
+-------------------------------------------------------+
| +---------------------------------------------------+ |
| | Khung quan hệ 5 đời đã đăng ký                [^] | |
| | • Line 0: [Cần xác định - Nhánh Cụ Lê Văn X]      | |
| |   └── Line 1 (Con) -> Line 2 (Cháu)               | |
| +---------------------------------------------------+ |
| +---------------------------------------------------+ |
| | Gợi ý điểm neo trên Cây Chính (Nếu nhận ra)   [^] | |  <-- Khối vàng hổ phách
| | [Tìm thành viên trên Sổ Họ để đề xuất điểm neo..] | |
| | [✓] Kiểm tra vòng lặp sớm: Hợp lệ (Không vòng)    | |
| | Ghi chú thẩm định Cửa 1 (*):                      | |
| | [Đúng thế thứ chi Ất, đề xuất nối dưới Cụ Lê Tộc] | |
| +---------------------------------------------------+ |
| Sticky Bottom Bar:                                    |
| [ Trả về sửa khung ]      [ Duyệt Khung Cửa 1 -> ]    |
+-------------------------------------------------------+
```

### 2.3 Màn hình 2: Phê duyệt Cửa 2 (`AdminMfoResultApproval`)
```text
+-------------------------------------------------------+
| [< Hàng đợi duyệt]  CỬA 2: DUYỆT HỒ SƠ & GHI SỔ[Nghe] |
+-------------------------------------------------------+
| +---------------------------------------------------+ |
| | 1. Kiểm tra điều kiện & Cảnh báo Reuse EM     [^] | |  <-- DefaultOpen = true
| | • Độ đầy đủ hồ sơ: [✓ 3/3 nút đã điền đủ 100%]    | |
| | • Cảnh báo dùng lại người trên Sổ Họ (1 nút):     | |
| |   (!) Nút Line 2 dùng lại EM #882 (Nguyễn Văn D)  | |
| +---------------------------------------------------+ |
| +---------------------------------------------------+ |
| | 2. Chốt điểm neo trên Cây Chính (Lô chưa neo) [^] | |  <-- Khối xanh dương
| | Đề xuất của Cửa 1: Cụ Lê Văn Tộc (ID: #102)       | |
| | Điểm neo chính thức (*): [Cụ Lê Văn Tộc (#102)  ] | |
| | Kiểu quan hệ gắn neo:                             | |
| | (•) Là con của điểm neo (AS_CHILD_OF_ANCHOR)      | |
| | ( ) Là vợ/chồng của điểm neo (AS_SPOUSE_OF_ANCHOR)| |
| | ( ) Là anh/chị/em của điểm neo (AS_SIBLING...)    | |
| | ( ) Trùng chính người này -> [Mở Gộp EM (FE-01)]  | |
| |                                                   | |
| | Ghi chú giải trình (Bắt buộc >= 15 ký tự nếu      | |
| | chọn điểm neo khác đề xuất Cửa 1):                | |
| | [_______________________________________________] | |
| +---------------------------------------------------+ |
| Sticky Bottom Bar:                                    |
| [ Trả về bổ sung ]      [ Phê duyệt & Ghi sổ chính ]  |
+-------------------------------------------------------+
```

### 2.4 Màn hình 3: Cấp quyền `UNANCHORED_GRANT` (Trong trang Quản lý Thành viên của Admin)
* Khối **Collapsible Card** dành cho `CLAN_ADMIN`:
  * Công tắc bật/tắt quyền: **"Cho phép lập lô 5L chưa có điểm neo (`UNANCHORED_GRANT`)"**.
  * Ô nhập hạn mức lô mở đồng thời: mặc định lấy từ cấu hình hệ thống (`2`), cho phép chỉnh sửa.
  * Ô chọn thời hạn hiệu lực: `7 ngày` / `14 ngày` (mặc định) / `30 ngày`.

### 2.5 Màn hình 4 & 5: `EntityResolutionWizardPage` & `CanonicalRedirectBanner`
* Giữ nguyên thiết kế Mobile-First 1 cột dọc đã đóng băng ở V2.0:
  * `EntityResolutionWizardPage`: Cảnh báo lệch đời & xung đột mặc định mở (`defaultOpen = true`), bắt buộc tích checkbox tham vấn Elder + ghi chú $\ge 15$ ký tự.
  * `CanonicalRedirectBanner`: Đặt tĩnh đầu nội dung (`Static Top-of-Content`), hiển thị 1 dòng kèm nút `[Nghe]` và nút đóng `[X]` ($\ge 44\text{px}$).

---

## 3. Mobile-First Doctrine, Collapsible Card & Elder Support Standards

1. **Single-Column Mobile-First (360px–390px):** Vùng chạm tối thiểu `44px × 44px`, khoảng cách `gap-3`, cấm cuộn ngang bảng nhiều cột, cấm phụ thuộc hover.
2. **Sticky Bottom Bar & Đệm đáy `pb-28`:** Mọi thanh hành động đáy `sticky bottom-0` đi kèm `pb-28` cho vùng nội dung phía trên.
3. **Collapsible Accordion Card:** Mọi Card có nút **Thu gọn / Mở ra** ($\ge 44\text{px}$) và nút **`[Nghe]`** (`TTS`). Card cảnh báo luôn mặc định mở (`defaultOpen = true`).
4. **Elder Support & No Toast Policy:** Cỡ chữ chính $\ge 16\text{px}$; thông báo trọng yếu dùng `ElderAlertOverlay` (3/4 màn hình, làm mờ nền sau, có nút `[Nghe]` và `[Đã hiểu]`) hoặc `InlineNoticeBanner`.

---

## 4. Từ điển Nhãn Hiển thị UI (Elder-Friendly Copywriting Dictionary)

| Thuật ngữ / Mã kỹ thuật | Nhãn hiển thị chuẩn trên UI |
| :--- | :--- |
| `ANCHORED_5L` | **Nhánh nối từ người gốc trên sổ Họ** |
| `UNANCHORED_5L_LOT` | **Lô 5 đời chưa gắn điểm neo (Chờ Hội đồng & Admin gắn neo)** |
| `UNANCHORED_GRANT` | **Quyền lập lô 5 đời chưa có điểm neo** |
| `SKELETON_NODE` | **Nút khung chưa điền thông tin cá nhân** |
| `Member Reuse Alert` | **Lưu ý: Đang sử dụng lại người đã có trên sổ Họ (Đã báo Quản trị viên)** |
| `AS_CHILD_OF_ANCHOR` | **Nối làm con của người được chọn** |
| `AS_SPOUSE_OF_ANCHOR` | **Nối làm vợ/chồng của người được chọn** |
| `AS_SIBLING_OF_ANCHOR` | **Nối làm anh/chị/em cùng cha mẹ với người được chọn** |
| `SAME_PERSON_AS_ANCHOR` | **Trùng chính người này trên sổ Họ (Chuyển sang Gộp hồ sơ)** |
| Giá trị rỗng (`null`, `undefined`, `""`) | **`"Chưa rõ"`**, **`"Chưa có thông tin"`**, hoặc **`"—"`**. Tuyệt đối cấm hiện `null`/`undefined`. |

---

## 5. Ma trận Ánh xạ Màn hình ↔ Route ↔ Component ↔ API (SSOT)

| Màn hình / Chức năng | Route & Route Guard | Component chính trong `src/` | API Endpoint chuẩn |
| :--- | :--- | :--- | :--- |
| **Adaptive 5L Builder (Cửa 1 & Cửa 2)** | `/op/mfo/plan`, `/op/mfo/plans/new`, `/op/mfo/plans/:id/work` (`<OpProtectedRoute>`) | `OpMfoPlanPage.jsx`, `OpMfoWorkbenchPage.jsx`, `MfoDeclaredTree.jsx` | `POST /api/mfo/plans/draft`, `POST /api/mfo/plans`, `POST /api/mfo/plans/:id/result` |
| **Tuyến tương thích cũ (`Deprecated`)** | `/op/mfo/small-trees`, `/op/small-trees` | Redirect sang `/op/mfo/plan` | Dùng chung `/api/mfo/plans` |
| **Thẩm định Cửa 1 (Khung Ý đồ)** | `/admin/mfo/plans`, `/admin/approval/op/:caseId` (`<AdminProtectedRoute>`) | `AdminMfoPlanPage.jsx`, `OpCaseDetailPage.jsx` | `POST /api/mfo/plans/:id/approve` |
| **Phê duyệt Cửa 2 & Chốt điểm neo** | `/admin/mfo/plans`, `/admin/approval/op/:caseId` (`<AdminProtectedRoute>`) | `AdminMfoPlanPage.jsx`, `OpApprovalPanel.jsx` | `POST /api/mfo/plans/:id/result/approve` |
| **Gộp hồ sơ trùng (2 Cửa)** | `/admin/entity-resolution` (`<AdminProtectedRoute>`) | `EntityResolutionWizardPage.jsx`, `EntityResolutionWizard.jsx` | `POST /api/entity-resolution/preview`, `POST /api/entity-resolution/merge` |
| **Duyệt yêu cầu gia nhập** | `/admin/approval` (`<AdminProtectedRoute>`) | `AdminUserApprovalPage.jsx` | `/api/auth/query-reviewable-users` + callback `fromJoinRequest` |

---

## 6. Rủi ro & Quy ước Triển khai (Risks & Implementation Conventions)

1. **Hạn mức `UNANCHORED_GRANT` cấu hình động:** Trên giao diện cấp quyền của Admin và thông báo giới hạn của EU, nhãn hiển thị số lượng lô tối đa phải đọc trực tiếp từ giá trị cấu hình của hệ thống/quyền (`max_open_unanchored_lots`, mặc định `2`), không viết cứng con số trong chuỗi giao diện.
2. **Hiển thị rõ trạng thái hết hạn `UNANCHORED_GRANT`:** Khi quyền hết hạn (`expires_at < NOW()`), tùy chọn *"Cần xác định điểm nối"* trên `Line 0` tự động ẩn đi; các lô đang ở `DRAFT` được gắn nhãn **"Đã tự động hủy do hết hạn ủy quyền"** (`GRANT_EXPIRED`), còn các lô đã nộp (`SUBMITTED_*`) vẫn hiển thị bình thường trong danh sách chờ duyệt.
3. **Giao diện Cửa 1 tối giản để không gây nhầm lẫn trách nhiệm:** Trên màn hình duyệt Cửa 1 (`AdminMfoPlanPage`), khối thông tin chi tiết cá nhân (nếu EU đã nhập sẵn theo chế độ Adaptive) được thu gọn mặc định (`defaultOpen = false`) với nhãn *"Thông tin chi tiết (Dành cho Cửa 2 kiểm tra)"*, giúp Trưởng chi / Elder tập trung 100% vào khung quan hệ và điểm neo.

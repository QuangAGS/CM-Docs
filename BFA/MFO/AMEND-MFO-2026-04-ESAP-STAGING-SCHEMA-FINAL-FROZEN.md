# AMENDMENT: CHUẨN HÓA SCHEMA HỒ SƠ TỜ KHAI CỬA 2 (ESAP 15 TRƯỜNG) & ĐỒNG BỘ DỮ LIỆU NOP → MFO

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã tài liệu (Document ID)** | `AMEND-MFO-2026-04-ESAP-STAGING-SCHEMA-V1.0` |
| **Phiên bản (Version)** | `1.0.0` |
| **Trạng thái (Status)** | `FINAL-FROZENDRAFT`  |
| **Ngày ban hành (Datetime)** | `2026-12-28T09:19:00+07:00` |
| **Phân hệ ảnh hưởng** | `MFO (Gate 2 / Tree Builder)`, `NOP → MFO Handoff` |
| **Tài liệu liên quan** | `AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen`, `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3`, `spaf.schema.js`, `mfoProfile.js` |

---

## 1. Bối cảnh & Vấn đề cần giải quyết (Context & Problem Statement)

1. **Đứt gãy dữ liệu giữa NOP và MFO Cửa 2:**
   - Ở luồng NOP (Onboarding), hồ sơ người đăng ký đã được chuẩn hóa theo bộ **12 trường SPF lõi** (`full_name`, `gender`, `is_alive`, `birth_date`, `death_date`, `is_clan`, `child_type`, `alias`, `origin_address`, `residence_address`, `contact`, `note`). Khi duyệt NOP (`nopHandoff.service.js`), hệ thống đã tạo `members` (`CHINH_THUC` cho `ANC-1`/`CLAN_SETUP`, `DU_BI` cho `ANC-0/2/3/4`) và **upsert an toàn bảng `addresses`**.
   - Tuy nhiên, tại **MFO Cửa 2**, giao diện `MfoPersonProfileSheet.jsx` mới hiển thị **6 trường tối giản** (`full_name`, `gender`, `is_alive`, `is_clan`, `birth_year`, `note`), còn `mfoProfile.js` đã whitelist sẵn các trường chi tiết ngày sinh/mất và `child_type` nhưng chưa đồng bộ 2 chiều với NOP. Điều này khiến người dùng (EU) phải nhập lặp lại thông tin (đặc biệt với Vợ/Chồng trong tình huống `ANC-0`).
2. **Xung đột hiệu năng & tính toàn vẹn của `addresses` / `contact`:**
   - Trong DB, `addresses` là thực thể **chia sẻ (shared entity)**. Nếu bắt nhập mới/chọn chi tiết địa chỉ ngay trong JSON `smp_staging_data` của Cửa 2 khi khai báo hàng loạt thành viên trên cây sẽ làm phình to staging payload, tăng độ khó cho EU khi chưa nhớ hết thông tin, và gây rủi ro trùng lặp bản ghi khi duyệt.
3. **Thiếu dữ liệu truy vết nguồn đóng góp (`created_by_member_id`):**
   - Cột `members.created_by_member_id` đã tồn tại trong schema nhưng chưa được ghi giá trị khi duyệt Cửa 2 (`approveResult`), làm thiếu căn cứ phân quyền bổ sung hồ sơ sau Cửa 2.

---

## 2. Quyết định kiến trúc (Architectural Decisions)

1. **Chuẩn hóa mô hình `ESAP` (Extended Standard Member Form — 15 trường):**
   - Kế thừa trọn vẹn **12 trường SPF lõi** từ NOP + bổ sung **3 trường kỹ thuật cây MFO** (`sibling_seq`, `child_order`, `is_anonymous`).
   - Sử dụng **cấu trúc phẳng (flat structure)** đồng nhất với `mfoProfile.js` và cột DB `members`:
     - Cụm sinh: `birth_day`, `birth_month`, `birth_year`, `is_birth_lunar`, `birth_note`.
     - Cụm mất: `death_day`, `death_month`, `death_year`, `is_death_lunar`, `death_note`.
   - Thiết lập **1 adapter duy nhất** để chuyển đổi 2 chiều giữa `spaf.spf.birth_date` / `death_date` (NOP) ↔ bộ trường phẳng `ESAP` (MFO Cửa 2).
2. **Phân tầng hiển thị & kiểm tra hợp lệ trên Cửa 2 (`MfoPersonProfileSheet`):**
   - **Nhóm Lõi Cửa 2 (Hiển thị mặc định):**
     - **Bắt buộc cứng (`profileError` / `submissionError`):** `full_name`, `gender`, `is_alive`, `is_clan`, và `child_type` (khi `kind === 'child'`).
     - **Hiển thị theo trạng thái `is_alive` (Tùy chọn / Optional để không chặn EU):**
       - Nếu `is_alive === true`: hiện **`birth_note`** để ghi chú nhanh thông tin sinh khi nhóm mở rộng đang ẩn.
       - Nếu `is_alive === false`: hiện **`death_note`** để ghi chú nhanh thông tin mất.
       - Khi bật nhóm mở rộng: đặt `birth_note` trong cụm `birth_*` và `death_note` trong cụm `death_*`.
     - Trường `note` chung: hiển thị dạng tùy chọn.
   - **Nhóm Bổ sung (Tùy chọn / Có thể ẩn hoặc nhập sau Cửa 2):**
     - `alias`, chi tiết `birth_day`/`birth_month`/`birth_year`/`is_birth_lunar`, chi tiết `death_day`/`death_month`/`death_year`/`is_death_lunar`.
     - **`origin_address`, `residence_address`, `contact` (`phone`, `email`)**: Luôn tồn tại trong schema `ESAP` (nullable/optional) nhưng **không bắt nhập ở Cửa 2**. Được quản lý ở bước *"Làm giàu hồ sơ sau Cửa 2"*.
3. **Kế thừa tự động từ NOP sang Cửa 2 (Zero Re-entry):**
   - Mở rộng `getSeedContext()` để có thể prefill thông tin thân nhân đã khai tại `onboarding_cases.metadata.spaf` (đặc biệt là Vợ/Chồng trong ca `ANC-0`) vào `profileStaging` ở Cửa 2.
4. **Ghi nhận `members.created_by_member_id` khi duyệt Cửa 2:**
   - Trong giao dịch `approveResult`, BE bắt buộc ghi ID người nộp tờ khai vào cột `members.created_by_member_id` cho mọi thành viên mới được sinh theo từng ca `ANC-x`.
   - **Nguyên tắc phân quyền sau Cửa 2:** `created_by_member_id` là căn cứ cho phép người khai báo ban đầu bổ sung thông tin hồ sơ. Tuy nhiên, ngay khi thành viên đó được liên kết tài khoản riêng (`EEU`), quyền chỉnh sửa thông tin cá nhân phải chuyển về chính chủ (hoặc Admin/Trưởng chi).

---

## 3. Bảng đặc tả ánh xạ ESAP (15 trường chuẩn)

| # | Trường ESAP | Nguồn | Nhóm Cửa 2 | Bắt buộc Cửa 2 | Ánh xạ DB / Ghi chú |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 1 | `full_name` | SPF | Lõi | Có | `members.full_name` |
| 2 | `gender` | SPF | Lõi | Có | `members.gender` (`NAM`/`NU`/`KHAC`) |
| 3 | `is_alive` | SPF | Lõi | Có | `members.is_alive` (boolean) |
| 4 | `is_clan` | SPF | Lõi | Có | `members.is_clan` (boolean) |
| 5 | `child_type` | SPF | Lõi (khi `child`) | Có (khi `child`) | `CON_DE`/`CON_RE`/`CON_DAU`/`CON_NUOI` |
| 6 | `birth_*` + `birth_note` | SPF + Ext | Lõi (`birth_note` khi sống) / Bổ sung | Không | `birth_day`, `birth_month`, `birth_year`, `is_birth_lunar`, `birth_note` |
| 7 | `death_*` + `death_note` | SPF + Ext | Lõi (`death_note` khi mất) / Bổ sung | Không | `death_day`, `death_month`, `death_year`, `is_death_lunar`, `death_note` |
| 8 | `note` | SPF | Lõi | Không | `members.note` |
| 9 | `alias` | SPF | Bổ sung | Không | `members.alias` |
| 10 | `origin_address` | SPF | Bổ sung (Sau Cửa 2) | Không | Quản lý qua bảng `addresses` chia sẻ |
| 11 | `residence_address` | SPF | Bổ sung (Sau Cửa 2) | Không | Quản lý qua bảng `addresses` chia sẻ |
| 12 | `contact` | SPF | Bổ sung (Sau Cửa 2) | Không | `{ phone, email }` |
| 13 | `sibling_seq` | MFO Ext | Kỹ thuật cây | Tự động | Canvas / thứ tự anh em |
| 14 | `child_order` | MFO Ext | Kỹ thuật cây | Tự động | Canvas / thứ tự con |
| 15 | `is_anonymous` | MFO Ext | Kỹ thuật cây | Tự động | Đánh dấu khuyết danh trên cây |

---

## 4. Phạm vi thay đổi mã nguồn (Implementation Scope)

1. **`FrontEnd/gia-pha-frontend/src/features/mfo/lib/mfoProfile.js`**:
   - Mở rộng whitelist `cleanProfile` đủ 15 trường `ESAP` (thêm `birth_note`, `death_note`, `alias`, `origin_address`, `residence_address`, `contact`).
   - Bổ sung adapter chuyển đổi 2 chiều `birth_date` / `death_date` ↔ trường phẳng.
   - Đảm bảo `profileError` và `submissionError` chỉ bắt buộc nhóm Lõi cứng.
2. **`FrontEnd/gia-pha-frontend/src/features/mfo/components/MfoPersonProfileSheet.jsx`**:
   - Giữ UX tiêu đề động (`Hồ sơ của người con này` / `Hồ sơ của người Vợ/Chồng này`).
   - Bổ sung hiển thị `child_type` (khi `kind === 'child'`), `birth_note` (khi `is_alive === true`), `death_note` (khi `is_alive === false`), và cụm mở rộng ngày/tháng/năm âm-dương lịch.
3. **`gia-pha-backend/src/modules/mfo/mfo.service.js`**:
   - Đồng bộ whitelist `saveStaging` theo `ESAP`.
   - Trong `approveResult`, ghi đầy đủ các trường phẳng `members` và **bắt buộc gán `members.created_by_member_id`** từ người nộp tờ khai.

---

## 5. Lịch sử thay đổi (Change Log)

| Phiên bản | Ngày giờ | Tác giả | Nội dung thay đổi |
| :--- | :--- | :--- | :--- |
| `1.0.0` | `2026-12-28T09:19:00+07:00` | Architecture Review | Khởi tạo Amendment chuẩn hóa ESAP 15 trường, phân tầng UI Cửa 2, tách `addresses`/`contact` sau Cửa 2 và quy định ghi `members.created_by_member_id`. |
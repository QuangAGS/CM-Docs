# Kế hoạch Triển khai Hợp nhất E2E (có Gap Analysis)
## RP/OP Onboarding ↔ Single 5L Pipeline — theo SPEC V2.1

**Mã tài liệu:** `PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.1-WITH-GAP`  
**Ngày:** 2026-12-01  
**Căn cứ:**  
- `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1.md`  
- Kết quả khảo sát source BE & FE hiện tại

---

## 1. Gap Analysis tổng hợp

| Hạng mục | Hiện trạng | Hành động | File liên quan |
|----------|------------|-----------|----------------|
| Lưu `rap_seed` | Chưa có | **Tạo mới / Patch** | `onboarding` service (khi tạo/cập nhật case) |
| Pre-checked Grant khi duyệt | Chưa có | **Patch** | `auth.service.js` hoặc membership approve service + UI duyệt |
| `source_onboarding_case_id` | Chưa có | **Patch** | Logic duyệt + `user_member_links.metadata` |
| API `seed-context` | Không tồn tại | **Tạo mới** | `mfo.controller.js`, `mfo.routes.js`, service mới hoặc trong `mfo.service.js` |
| One-Time Seed Consumption | Chưa có | **Patch** | Logic tạo lô MFO đầu tiên + metadata |
| Auto-Pass Gate 1 (Clan-Setup) | Chưa có | **Patch** | `mfoPlanProcess.definition.js` |
| API `return-to-gate1` | Không tồn tại | **Tạo mới** | `mfo.controller.js`, `mfo.routes.js`, process definition |
| UI duyệt có khối Grant | Chưa có | **Patch** | Màn hình duyệt user / onboarding (FE) |
| `OpMfoPlanPage` dùng seed | Chỉ dùng grant status | **Patch** | `OpMfoPlanPage.jsx` + `mfoApi.js` |
| SP-CORE / SP-EXTENDED | Chưa phân tầng | **Patch** | Form RAP (Join / Setup) |
| Deduplication ≥ 75 khóa duyệt | Chưa có | **Patch** | Logic duyệt + UI |

---

## 2. Chi tiết file cần tạo mới / cần patch

### Backend

| File | Hành động | Nội dung chính |
|------|-----------|----------------|
| `src/modules/mfo/mfo.seed.js` | **Tạo mới** | Logic đọc `rap_seed`, kiểm tra đã tiêu thụ chưa, trả về seed-context |
| `src/modules/mfo/mfo.controller.js` | **Patch** | Thêm handler `getSeedContext`, `returnToGate1` |
| `src/modules/mfo/mfo.routes.js` | **Patch** | Đăng ký `GET /plans/seed-context`, `POST /plans/:id/result/return-to-gate1` |
| `src/modules/mfo/definitions/mfoPlanProcess.definition.js` | **Patch** | Thêm nhánh Auto-Pass Gate 1 cho `lot_mode = CLAN_SETUP` |
| `src/modules/auth/auth.service.js` (hoặc service duyệt membership) | **Patch** | Khi `DA_DUYET`: đọc `needs_unanchored_grant`, gọi cấp grant nếu Admin chấp thuận, ghi `source_onboarding_case_id` |
| `src/modules/onboarding/*` (service tạo/cập nhật case) | **Patch** | Lưu `rap_seed` vào `onboarding_cases.metadata` |
| `src/modules/mfo/mfo.draft.js` hoặc `mfo.service.js` | **Patch** | Khi tạo lô đầu tiên: đánh dấu seed đã tiêu thụ |

### Frontend

| File | Hành động | Nội dung chính |
|------|-----------|----------------|
| `src/features/mfo/api/mfoApi.js` | **Patch** | Thêm `getSeedContext()`, `returnToGate1(id)` |
| `src/pages/OpMfoPlanPage.jsx` | **Patch** | Gọi `getSeedContext` khi vào trang, tự chọn mode và điền sẵn Line 0 nếu có seed chưa tiêu thụ |
| Màn hình duyệt user / onboarding (ví dụ `AdminUserApprovalPage.jsx` hoặc tương đương) | **Patch** | Thêm khối Pre-checked Grant (tích sẵn, cho phép bỏ tích) |
| Form RAP (JoinClan / ClanSetup) | **Patch** | Phân tầng SP-CORE bắt buộc / SP-EXTENDED tùy chọn; lưu vào cấu trúc `rap_seed` |

---

## 3. Thứ tự triển khai đề xuất (đã điều chỉnh theo Gap)

1. **Backend nền tảng seed**  
   - Patch lưu `rap_seed`  
   - Tạo `mfo.seed.js` + API `seed-context`  
   - Patch duyệt RP/OP (Pre-checked Grant + `source_onboarding_case_id`)

2. **Backend luồng MFO**  
   - Patch Auto-Pass Gate 1  
   - Tạo API `return-to-gate1`  
   - Patch đánh dấu seed đã tiêu thụ

3. **Frontend**  
   - Patch `mfoApi.js`  
   - Patch `OpMfoPlanPage.jsx`  
   - Patch màn hình duyệt (khối Grant)  
   - Patch form RAP (SP-CORE / SP-EXTENDED)

4. **Kiểm thử**  
   - Bổ sung test cho QA-E2E-05, 06, 09, 11, 12

---

## 4. Ghi chú

- Các file và logic của Wave 1–4 (grant API, UNANCHORED mode, Early Cycle Check, Adaptive…) **giữ nguyên**, chỉ mở rộng.
- Không cần tạo lại bảng hay thay đổi lớn về schema ngoài việc sử dụng `metadata` đã có.
- Ưu tiên làm Backend trước để Frontend có API gọi.

---

**Trạng thái:** Sẵn sàng để chia việc theo từng lát.

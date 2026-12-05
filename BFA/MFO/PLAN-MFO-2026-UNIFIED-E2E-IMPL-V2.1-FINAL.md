# KẾ HOẠCH TRIỂN KHAI HỢP NHẤT E2E: RP/OP ONBOARDING ↔ SINGLE 5L PIPELINE (v2.1 FROZEN)

**Mã tài liệu:** `PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.1-FROZEN`  
**Phiên bản:** 2.1 (Frozen — Sẵn sàng triển khai)  
**Ngày cập nhật:** 01/12/2026  

**Căn cứ pháp lý & kỹ thuật:**
* Đặc tả nghiệp vụ đóng băng: `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1.md`
* Hạ tầng nền tảng đã triển khai: Wave 1–4 (Grant API, UNANCHORED mode, Early Cycle Check, Adaptive 5L Window)

---

## 1. TỔNG QUAN KIẾN TRÚC & LUỒNG NGHIỆP VỤ E2E

Tài liệu này quy định thiết kế kỹ thuật đóng băng và lộ trình triển khai hợp nhất quy trình **Đăng ký & Gia nhập Dòng họ (RP/OP Onboarding)** với **Đường ống Khai báo Phả hệ Cửa sổ 5 Đời (Single 5L Pipeline - MFO)**.

### Sơ đồ Luồng Nghiệp vụ Hợp nhất (BPMN 2.0 Swimlane)

```mermaid
flowchart TD
    %% Styles
    classDef eu fill:#1e3a8a,stroke:#172554,stroke-width:2px,color:#ffffff
    classDef elder fill:#0d9488,stroke:#115e59,stroke-width:2px,color:#ffffff
    classDef admin fill:#d97706,stroke:#78350f,stroke-width:2px,color:#ffffff
    classDef sys fill:#334155,stroke:#0f172a,stroke-width:2px,color:#f8fafc,stroke-dasharray: 5 5
    classDef gate fill:#fef08a,stroke:#ca8a04,stroke-width:2px,color:#854d0e,font-weight:bold

    subgraph EU ["1. END USER (THÀNH VIÊN ĐĂNG KÝ / KHAI BÁO)"]
        U1([Bắt đầu RP/OP]):::eu --> U2[Điền Form RAP: SP-CORE bắt buộc & SP-EXTENDED]:::eu
        U2 --> U3[Gửi hồ sơ Onboarding Case]:::eu
        U3 -. Chờ duyệt .-> U4[Truy cập OpMfoPlanPage]:::eu
        U4 --> U5[Tạo Lô MFO đầu tiên với Line 0 điền sẵn]:::eu
        U5 --> U6[Vẽ cây 5 đời: Dotted Box / Solid Box]:::eu
        U6 --> U7[Nộp Lô MFO]:::eu
    end

    subgraph SYS_RP ["2. HỆ THỐNG ONBOARDING & DEDUPLICATION"]
        S1[(Lưu rap_seed vào onboarding_cases.metadata)]:::sys
        S2{Chạy Deduplication Score >= 75?}:::gate
        S3[Gắn cờ cảnh báo trùng lặp]:::sys
        U3 --> S1 --> S2
        S2 -- Có --> S3
        S2 -- Không --> A1
        S3 --> A1
    end

    subgraph ADMIN ["3. CLAN_ADMIN / SYSTEM_ADMIN"]
        A1[Xem hồ sơ duyệt + Khối Pre-checked Grant]:::admin
        A2{Score >= 75 & Chưa xác nhận?}:::gate
        A3[Bắt buộc tích confirmDistinctPerson]:::admin
        A4[Duyệt DA_DUYET - DB Transaction]:::admin
        A1 --> A2
        A2 -- Có --> A3 --> A4
        A2 -- Không --> A4
    end

    subgraph SYS_MFO ["4. HỆ THỐNG MFO 5L ENGINE"]
        M1[(Cấp UNANCHORED_GRANT & Ghi source_onboarding_case_id)]:::sys
        M2[GET /plans/seed-context: Trả mode & Line 0]:::sys
        M3[(Atomic Update: Tiêu thụ rap_seed 1 lần duy nhất)]:::sys
        M4{lot_mode == CLAN_SETUP?}:::gate
        M4_1[Chạy Early Cycle Check]:::sys
        M5[Auto-Pass Gate 1: plan_ok = true]:::sys
        M6([Hợp nhất Cây Phả hệ Chính thức]):::sys

        A4 --> M1
        U4 --> M2
        U5 --> M3
        U7 --> M4
        M4 -- Có --> M4_1 --> M5 --> E2
        M4 -- Không --> E1
    end

    subgraph GATE ["5. KIỂM DUYỆT 2 CỬA (ELDER / CLAN_ADMIN)"]
        E1[Cửa 1: Thẩm định Điểm neo & Cấu trúc Lô]:::elder
        G1{Đạt Cửa 1?}:::gate
        E2[Cửa 2: Thẩm định Kết quả & Entity Resolution]:::admin
        G2{Đạt Cửa 2?}:::gate
        E3[Gọi POST /plans/:id/result/return-to-gate1]:::admin

        E1 --> G1
        G1 -- Đạt --> E2
        G1 -- Trả lại --> U6
        E2 --> G2
        G2 -- Đạt --> M6
        G2 -- Sai điểm neo --> E3
        E3 -. Reset plan_ok = false, giữ Dotted Box .-> E1
    end
```

---

## 2. GAP ANALYSIS & DANH MỤC TÁC ĐỘNG SOURCE CODE

| Hạng mục | Hiện trạng (Sau Wave 1–4) | Hành động | Module / File liên quan |
| :--- | :--- | :--- | :--- |
| **Lưu trữ `rap_seed`** | Chưa có cấu trúc chuẩn | **Patch** | `src/modules/onboarding/*` (Case create/update service) |
| **Deduplication $\ge 75$** | Chưa kiểm tra trùng khi duyệt | **Tạo mới / Patch** | `src/modules/onboarding/deduplication.service.js` + Service duyệt |
| **Pre-checked Grant & Traceability** | Duyệt tách rời với cấp Grant | **Patch** | `src/modules/auth/auth.service.js` (hoặc Membership Approve) |
| **API `seed-context`** | Chưa tồn tại | **Tạo mới** | `src/modules/mfo/mfo.seed.js`, `mfo.controller.js`, `mfo.routes.js` |
| **One-Time Seed Consumption** | Chưa khóa tiêu thụ 1 lần | **Patch** | `src/modules/mfo/mfo.draft.js` / `mfo.service.js` |
| **Auto-Pass Gate 1** | Mọi lô đều phải qua Cửa 1 | **Patch** | `src/modules/mfo/definitions/mfoPlanProcess.definition.js` |
| **API `return-to-gate1`** | Chưa có luồng trả ngược từ Cửa 2 | **Tạo mới** | `mfo.controller.js`, `mfo.routes.js`, `mfoPlanProcess.definition.js` |
| **FE: Form RAP phân tầng** | Chưa tách SP-CORE / SP-EXTENDED | **Patch** | Form RAP (`JoinClan` / `ClanSetup`) |
| **FE: UI Duyệt & Grant** | Thiếu khối Grant & khóa trùng lặp | **Patch** | `AdminUserApprovalPage.jsx` (hoặc màn hình duyệt tương đương) |
| **FE: Khởi tạo Lô từ Seed** | Chỉ đọc trạng thái Grant | **Patch** | `src/features/mfo/api/mfoApi.js`, `src/pages/OpMfoPlanPage.jsx` |

---

## 3. ĐẶC TẢ KỸ THUẬT BẮT BUỘC (TECHNICAL SPECIFICATIONS)

### 3.1 Data Contracts (SSOT)

**Quy tắc đặt tên:** Backend và Database sử dụng chuẩn `snake_case`. Tầng API Client ở Frontend chịu trách nhiệm ánh xạ sang `camelCase` nếu cần thiết.

#### A. Cấu trúc `onboarding_cases.metadata.rap_seed`

```json
{
  "rap_version": "2.1",
  "intent": "CLAN_JOIN | CLAN_SETUP",
  "needs_unanchored_grant": false,
  "anchor_discovery_status": "KNOWN_EP | UNKNOWN_EP | null",
  "suggested_lot_title": "string | null",
  "source_citation": "string | null",
  "sp_core": {
    "full_name": "string",
    "gender": "NAM | NU | KHAC",
    "birth_year": 1975,
    "is_alive": true,
    "primary_parent_name": "string"
  },
  "sp_extended": {},
  "consumed_by_proposal_id": "uuid | null",
  "consumed_at": "ISO8601 | null"
}
```

#### B. Response của `GET /api/mfo/plans/seed-context`

```json
{
  "ok": true,
  "mode": "UN_EP | EP_LOCKED | CLAN_SETUP | MANUAL",
  "auto_pass_gate1": false,
  "drawing_direction": "TOP_DOWN_ONLY | BIDIRECTIONAL_5L",
  "line0_prefill": {
    "full_name": "string | null",
    "lot_title": "string | null",
    "source_citation": "string | null"
  },
  "seed_available": true,
  "seed_consumed": false
}
```

### 3.2 Quản lý Giao dịch (Transaction) & Đồng thời (Concurrency)

1. **Tính toàn vẹn khi duyệt RP/OP (`DA_DUYET`):**
   * Toàn bộ thao tác cập nhật trạng thái hồ sơ, kích hoạt cấp `UNANCHORED_GRANT` (nếu checkbox Grant được chọn), và ghi `source_onboarding_case_id` vào `user_member_links.metadata` **bắt buộc bọc trong một Database Transaction**. Bất kỳ bước nào thất bại phải rollback toàn bộ.

2. **One-Time Seed Consumption (Chống Race Condition):**
   * Khi người dùng tạo lô MFO đầu tiên từ seed, hệ thống thực hiện cập nhật nguyên tử (Atomic Update) đồng thời cả `consumed_by_proposal_id` và `consumed_at`:

```sql
UPDATE onboarding_cases
SET metadata = jsonb_set(
  jsonb_set(
    metadata,
    '{rap_seed,consumed_by_proposal_id}',
    to_jsonb(:proposalId::text)
  ),
  '{rap_seed,consumed_at}',
  to_jsonb(:consumedAt::text)
)
WHERE id = :caseId
  AND (metadata->'rap_seed'->>'consumed_by_proposal_id') IS NULL;
```

   * **Xử lý kết quả cập nhật:**
     * Nếu `rowCount === 1`: Xác nhận tiêu thụ seed thành công và gắn `source_onboarding_case_id` vào lô MFO vừa tạo.
     * Nếu `rowCount === 0` (trường hợp race condition do tab/request khác đã tiêu thụ seed trước đó): **Hệ thống ghi log cảnh báo (`WARN: Seed already consumed for caseId`) và vẫn tạo lô MFO thành công theo luồng thông thường (không gắn seed vào lô này).**

### 3.3 Cơ chế Chống trùng lặp (Deduplication $\ge 75$ điểm)

* **Logic tính điểm (`deduplication.service.js`):** So khớp đa trường giữa `sp_core` của hồ sơ với các `members` hiện có trong phả hệ dựa trên `normalized_name`, `birth_year`, và `father_name` / `mother_name`.
* **Ràng buộc Backend:** Khi API duyệt nhận yêu cầu `DA_DUYET`, nếu hệ thống tính được `dedup_score >= 75` mà payload thiếu tham số `confirm_distinct_person: true`, API trả về mã lỗi `HTTP 422 Unprocessable Entity` kèm danh sách các ứng viên trùng lặp.
* **Hành vi Frontend:** Màn hình duyệt hiển thị cảnh báo đỏ danh sách người nghi trùng, vô hiệu hóa nút **Phê duyệt** cho đến khi Admin tích chọn checkbox xác nhận *"Tôi xác nhận đây là nhân vật độc lập, không trùng lặp với danh sách trên"*.

### 3.4 Ma trận Guard & State cho `POST /api/mfo/plans/:id/result/return-to-gate1`

| Thuộc tính | Quy định kỹ thuật |
| :--- | :--- |
| **Trạng thái hợp lệ (Pre-condition)** | Lô đang ở trạng thái chờ thẩm định Cửa 2 (`UNDER_REVIEW`), cờ `plan_ok === true`, và cờ `result_ok` chưa được chốt (`false`/`null`). |
| **Phân quyền (RBAC)** | Chỉ cho phép vai trò `CLAN_ADMIN` hoặc `SYSTEM_ADMIN` thực thi. |
| **Payload bắt buộc** | `{ "reason": "string (tối thiểu 10 ký tự)" }` |
| **Chuyển đổi trạng thái (State Transition)** | Đặt lại `plan_ok = false`, chuyển trạng thái lô về hàng đợi Cửa 1 (`PENDING_GATE1`), lưu `return_reason` và audit log người thực hiện. |
| **Bảo toàn dữ liệu nhánh** | **Giữ nguyên** `proposed_anchor_member_id` và toàn bộ cấu trúc Dotted Box / Solid Box đã vẽ để người duyệt Cửa 1 và người khai báo có cơ sở đối chiếu, chỉnh sửa. |

### 3.5 Tương thích ngược & Cơ chế Rollback / Feature Flag

* **Backward Compatibility:** Đối với các `onboarding_cases` cũ (tạo trước bản V2.1) không có trường `rap_seed` trong `metadata`, API `GET /plans/seed-context` mặc định trả về `mode: "MANUAL"`, `seed_available: false`. Frontend tự động fallback về luồng hoạt động chuẩn của Wave 1–4.
* **Feature Flag & Rollback nhanh:**
  * Cấu hình biến môi trường `ENABLE_MFO_RAP_SEED=true|false` (mặc định `true`).
  * Khi cần rollback khẩn cấp mà không phải revert code: Chuyển `ENABLE_MFO_RAP_SEED=false`. Khi cờ này tắt, `GET /plans/seed-context` luôn trả về `mode: "MANUAL"`, `seed_available: false` và bỏ qua bước tiêu thụ seed, đưa toàn bộ hệ thống vận hành an toàn theo luồng Wave 1–4.

---

## 4. LỘ TRÌNH TRIỂN KHAI THEO LÁT CẮT DỌC (VERTICAL SLICES)

Mỗi lát cắt được thiết kế để có thể **phát triển, merge và kiểm thử độc lập** theo đúng trình tự phụ thuộc:

### Lát 1: RP/OP Approval & Seed Capture
* **Mục tiêu:** Thu thập dữ liệu hạt giống từ form đăng ký, kiểm soát trùng lặp và cấp quyền tự động khi duyệt.
* **Phạm vi công việc:**
  1. Cập nhật Form RAP (`JoinClan` / `ClanSetup`) phân tầng trường bắt buộc (`SP-CORE`) và tùy chọn (`SP-EXTENDED`), lưu payload chuẩn `rap_seed` vào `onboarding_cases.metadata`.
  2. Xây dựng `deduplication.service.js` và chặn `HTTP 422` tại API duyệt khi `dedup_score >= 75` mà thiếu `confirm_distinct_person`.
  3. Bổ sung khối **Pre-checked Grant** trên UI duyệt và bọc Transaction cho luồng `DA_DUYET` (cấp `UNANCHORED_GRANT` + ghi `source_onboarding_case_id`).

### Lát 2: MFO Seed Consumption & Auto-Pass
* **Mục tiêu:** Tự động khởi tạo ngữ cảnh lô MFO từ hạt giống đã duyệt và rút gọn quy trình cho trường hợp lập mới dòng họ.
* **Phạm vi công việc:**
  1. Xây dựng `mfo.seed.js`, endpoint `GET /api/mfo/plans/seed-context` và tích hợp cờ `ENABLE_MFO_RAP_SEED`.
  2. Cập nhật `mfoPlanProcess.definition.js`: Kích hoạt nhánh Auto-Pass Gate 1 (`plan_ok = true`) cho `lot_mode = CLAN_SETUP`. **Lưu ý bắt buộc: Vẫn phải thực thi đầy đủ bước `Early Cycle Check` trước khi cho phép Auto-Pass Gate 1.**
  3. Triển khai cơ chế One-Time Seed Consumption bằng SQL nguyên tử khi tạo lô đầu tiên (bao gồm log cảnh báo và tạo lô bình thường khi `rowCount === 0`).
  4. Cập nhật `mfoApi.js` và `OpMfoPlanPage.jsx` để tự động chọn mode và điền sẵn dữ liệu `Line 0`.

### Lát 3: Gate 1 Return Loop & E2E QA
* **Mục tiêu:** Hoàn thiện vòng lặp trả hồ sơ từ Cửa 2 về Cửa 1 và nghiệm thu toàn diện luồng E2E.
* **Phạm vi công việc:**
  1. Xây dựng endpoint `POST /api/mfo/plans/:id/result/return-to-gate1` kèm đầy đủ kiểm tra Guard & RBAC.
  2. Bổ sung nút thao tác **Trả về Cửa 1** (kèm modal nhập lý do) trên giao diện thẩm định Cửa 2.
  3. Thực thi bộ kiểm thử nghiệm thu E2E (tự động & thủ công) phủ kín các kịch bản trọng yếu.

---

## 5. MA TRẬN TIÊU CHÍ NGHIỆM THU (QA ACCEPTANCE CRITERIA)

| Mã Kịch bản | Tên Kịch bản | Điều kiện đầu vào | Kết quả mong đợi (Expected Result) |
| :--- | :--- | :--- | :--- |
| **QA-E2E-05** | Luồng Join Clan chưa rõ điểm neo (`UNKNOWN_EP`) | User gửi RAP với `intent = CLAN_JOIN`, Admin duyệt giữ nguyên tích Pre-checked Grant. | User được cấp `UNANCHORED_GRANT`; vào `OpMfoPlanPage` tự động chọn `UN_EP`, điền sẵn Line 0; tạo lô xong thì `seed_consumed = true`. |
| **QA-E2E-06** | Luồng lập mới dòng họ (`CLAN_SETUP`) | User gửi RAP `CLAN_SETUP`, Admin duyệt, User nộp lô MFO đầu tiên. | Hệ thống chạy `Early Cycle Check` hợp lệ, sau đó **Auto-Pass Gate 1** (`plan_ok = true`) và chuyển thẳng sang hàng đợi Cửa 2. |
| **QA-E2E-09** | Chặn trùng lặp $\ge 75$ điểm khi duyệt RP/OP | Hồ sơ mới có `sp_core` trùng khớp $\ge 75$ điểm với thành viên đã có trên cây. | Nút Phê duyệt bị khóa trên UI; gọi thẳng API bị chặn `422` nếu thiếu `confirm_distinct_person: true`. |
| **QA-E2E-11** | Trả ngược lô từ Cửa 2 về Cửa 1 (`return-to-gate1`) | Lô đang ở Cửa 2 (`plan_ok = true`), `CLAN_ADMIN` phát hiện sai điểm neo Dotted Box. | Gọi API thành công; `plan_ok` reset về `false`, lô quay lại Cửa 1, lý do trả về được lưu và `proposed_anchor_member_id` vẫn giữ nguyên. |
| **QA-E2E-12** | Chống tiêu thụ Seed 2 lần (Concurrency & Replay) | User mở 2 tab tạo lô đồng thời hoặc tạo lô thứ 2 sau khi đã tạo lô đầu tiên. | Chỉ lô đầu tiên (`rowCount = 1`) gắn seed; tab còn lại (`rowCount = 0`) ghi log cảnh báo và tạo lô bình thường không gắn seed. |
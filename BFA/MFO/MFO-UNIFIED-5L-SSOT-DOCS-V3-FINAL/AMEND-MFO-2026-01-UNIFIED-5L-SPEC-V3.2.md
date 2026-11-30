# AMEND-MFO-2026-01: Đặc tả Kiến trúc Single 5L Pipeline, Adaptive Two-Gate & Hợp đồng API

**Mã tài liệu:** `AMEND-MFO-2026-01-UNIFIED-5L-SPEC-V3.2`  
**Ngày đóng băng (Freeze Date):** 2026-11-29  
**Phiên bản:** 3.2 (Thay thế V3.1 — Loại bỏ Kho UST độc lập, quy về Single 5L Pipeline trên bảng `proposals` & chiến lược Deprecate/Migrate `small_trees`)  
**Trạng thái tài liệu:** **FINAL FROZEN (APPROVED FOR IMPLEMENTATION)** — Chuẩn kỹ thuật cho Database (`schema.prisma`), Backend (`gia-pha-backend`) và Frontend (`gia-pha-frontend`)  
**Tiêu chuẩn áp dụng:** ISO/IEC/IEEE 29148 & ACID Graph Safety Doctrine  

---

## Mục lục & Chỉ mục Tra cứu (Document Index)

* **0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)**
* **1. Bối cảnh & Mục tiêu Kỹ thuật (Business Context & Technical Objectives)**
* **2. Thiết kế Lược đồ Cơ sở Dữ liệu (`prisma/schema.prisma`)**
  * 2.1 Chuẩn hóa Bảng `proposals` làm Single 5L Pipeline (Schema Version 4)
  * 2.2 Cấu trúc Cấp quyền `UNANCHORED_GRANT` trên `user_member_links` & `system_configs`
  * 2.3 Chiến lược Deprecate & Migrate Một lần Bảng `small_trees` Cũ
* **3. Các Chốt chặn Bất biến An toàn (Safety Invariants `INV-01` $\rightarrow$ `INV-08`)**
* **4. Hợp đồng API Chuẩn (REST API Contract Specification)**
  * 4.1 `POST /api/mfo/plans/draft` & `POST /api/mfo/plans` (Adaptive 5L Submit)
  * 4.2 `POST /api/mfo/plans/:id/approve` (Cửa 1: Duyệt Khung Ý đồ + Đề xuất Neo + Early Cycle Check)
  * 4.3 `POST /api/mfo/plans/:id/result` (Cửa 2: Nộp Chi tiết Nút & Cảnh báo Reuse EM)
  * 4.4 `POST /api/mfo/plans/:id/result/approve` (Cửa 2: Chốt Điểm neo, Duyệt Chi tiết & Ghi Cây Chính)
  * 4.5 `POST /api/mfo/grants/unanchored` (Cấp & Thu hồi `UNANCHORED_GRANT`)
  * 4.6 `POST /api/entity-resolution/merge` (Hợp nhất Hồ sơ Trùng kèm Bằng chứng Cửa 1)
* **5. Sơ đồ Tuần tự Kỹ thuật (Sequence Diagram: Adaptive Two-Gate & Anchor-on-Approve)**
* **6. Rủi ro & Quy ước Triển khai (Risks & Implementation Conventions)**
* **7. Tiêu chí Nghiệm thu & Chốt chặn Kiểm thử (Acceptance Criteria & QA Gates)**

---

## 0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)

* **Single 5L Pipeline:** Kiến trúc lưu trữ và xử lý mọi lô đóng góp phả đồ trên duy nhất bảng `proposals` (`ticket_type = 'MFO_5L_LOT'`), loại bỏ hoàn toàn vòng đời độc lập của bảng `small_trees`.
* **`lot_mode`:** Chế độ khởi tạo của một lô 5L:
  * `ANCHORED`: Lô 5L mặc định, bắt buộc có `origin_member_id != NULL` trỏ tới một `EM` trên Cây Chính.
  * `UNANCHORED`: Lô 5L đặc biệt có `origin_member_id = NULL`, chỉ được khởi tạo khi user có `UNANCHORED_GRANT` còn hiệu lực.
  * `CLAN_SETUP`: Lô 5L khởi tạo dòng họ mới của `CLAN_ADMIN` khi Cây Chính đang rỗng.
* **`UNANCHORED_GRANT`:** Bản ghi cấu hình quyền đặc biệt cấp cho một `EEU`, gồm `enabled: boolean`, `max_open_lots: number` (mặc định đọc từ `system_configs`), `granted_by: string`, `granted_at: ISO-8601`, `expires_at: ISO-8601` (`7` đến `30` ngày).
* **`anchor_relation_type`:** Enum 4 kiểu quan hệ khi Cửa 2 gắn `Line 0` của lô `UNANCHORED` vào `resolved_anchor_member_id` trên Cây Chính:
  * `AS_CHILD_OF_ANCHOR`: `Line 0` là con của điểm neo trên Cây Chính.
  * `AS_SPOUSE_OF_ANCHOR`: `Line 0` là vợ/chồng của điểm neo trên Cây Chính.
  * `AS_SIBLING_OF_ANCHOR`: `Line 0` là anh/chị/em cùng cha/mẹ với điểm neo trên Cây Chính.
  * `SAME_PERSON_AS_ANCHOR`: `Line 0` trùng chính người đó trên Cây Chính (kích hoạt `Entity Resolution` nếu có sai khác thuộc tính và nối các đời con cháu `Line 1..4` xuống dưới `resolved_anchor_member_id`).

---

## 1. Bối cảnh & Mục tiêu Kỹ thuật (Business Context & Technical Objectives)

1. **Một Nguồn Sự Thật Duy Nhất (`Single Source of Truth`):** Hợp nhất toàn bộ quy trình 5L và đóng góp nhánh chưa neo về bảng `proposals`, tránh phân mảnh trạng thái giữa `proposals` và `small_trees`.
2. **Đơn giản hóa Đồ thị Tạm:** Cấm gối đầu nhiều lô trước khi gắn neo; mỗi lô `UNANCHORED` là một lô 5L độc lập duy nhất, chỉ được phép gối đầu sau khi Cửa 2 đã gắn neo và ghi sổ lên Cây Chính.
3. **Bảo toàn 100% Động cơ Phase 1:** Giữ nguyên cơ chế `Dual-Write` sang `parentages`, `member_generation_assertions`, `SYS_CIT::CONFLICT_MERGE::`, `pg_advisory_xact_lock`, `DFS Cycle Detector`, `BFS GenerationRecomputation` và `Canonical Redirect`.

---

## 2. Thiết kế Lược đồ Cơ sở Dữ liệu (`prisma/schema.prisma`)

### 2.1 Chuẩn hóa Bảng `proposals` làm Single 5L Pipeline (Schema Version 4)
Mọi lô 5L được lưu trong bảng `proposals` hiện có với `payload_schema_version = 4`:

```json
{
  "lot_mode": "ANCHORED | UNANCHORED | CLAN_SETUP",
  "declaration_mode": "SELF | PROXY",
  "lot_title": "Nhánh Cụ Lê Văn X - Chi Ất",
  "source_citation": "Gia phả chép tay năm 1998",
  "line0": {
    "selection_type": "BOOK_MEMBER | NEED_IDENTIFICATION",
    "origin_member_id": "uuid-if-BOOK_MEMBER-or-null",
    "is_concretized": true,
    "concretized_data": {
      "full_name": "Cụ Lê Văn X",
      "gender": "NAM",
      "is_alive": false,
      "birth_year": 1910
    }
  },
  "nodes": [
    {
      "temp_node_id": "node-1",
      "line": 1,
      "relation_type": "CHILD | SPOUSE | SIBLING",
      "parent_temp_id": "line-0",
      "is_concretized": true,
      "concretized_data": {
        "full_name": "Ông Lê Văn Y",
        "gender": "NAM",
        "is_alive": true,
        "birth_year": 1940,
        "reused_existing_member_id": "uuid-or-null",
        "is_reused_existing_member": false
      }
    }
  ],
  "reused_existing_members": [],
  "gate1": {
    "plan_ok": true,
    "reviewed_by": "user-uuid",
    "reviewed_role": "BRANCH_HEAD",
    "reviewed_at": "2026-11-29T10:00:00Z",
    "note": "Đúng thế thứ chi Ất",
    "proposed_anchor_member_id": "uuid-or-null"
  },
  "gate2": {
    "result_ok": false,
    "resolved_anchor_member_id": "uuid-or-null",
    "anchor_relation_type": "AS_CHILD_OF_ANCHOR | AS_SPOUSE_OF_ANCHOR | AS_SIBLING_OF_ANCHOR | SAME_PERSON_AS_ANCHOR | null",
    "anchor_override_note": "string-or-null"
  }
}
```

### 2.2 Cấu trúc Cấp quyền `UNANCHORED_GRANT`
* Trên `system_configs`: Khai báo cấu hình toàn cục `MFO_UNANCHORED_GRANT_DEFAULTS = { "defaultMaxOpenLots": 2, "minDurationDays": 7, "maxDurationDays": 30, "defaultDurationDays": 14 }`.
* Trên `user_member_links` (hoặc cột `metadata Json?`): Lưu thông tin cấp quyền theo từng `(tenant_id, user_id)`:
  ```json
  {
    "unanchored_grant": {
      "enabled": true,
      "max_open_lots": 2,
      "granted_by": "admin-user-id",
      "granted_at": "2026-11-29T09:00:00Z",
      "expires_at": "2026-12-13T09:00:00Z"
    }
  }
  ```

### 2.3 Chiến lược Deprecate & Migrate Một lần Bảng `small_trees` Cũ
* **Trạng thái bảng `small_trees`:** Đánh dấu **`DEPRECATED (Read-Only Archive)`**. Cấm mọi thao tác `INSERT` / `UPDATE` mới vào `small_trees` từ phiên bản này.
* **Script Migrate Một lần (`one-time idempotent migration`) cho các bản ghi cũ chưa đóng:**
  1. `status = 'NHAP'` $\rightarrow$ Chuyển sang `proposals` với `status = 'DRAFT'`, `lot_mode = 'ANCHORED'`, `origin_member_id = root_member_id`, gán `migrated_from_small_tree_id = small_trees.id`.
  2. `status = 'CHO_GHEP'` (chưa có `gate1_verified_at`) $\rightarrow$ Chuyển sang `proposals` với `status = 'SUBMITTED_PLAN'`.
  3. `status = 'CHO_GHEP'` (đã có `gate1_verified_at`) $\rightarrow$ Chuyển sang `proposals` với `status = 'SUBMITTED_RESULT'`, `gate1.plan_ok = true`.
  4. `status = 'DA_GHEP'` hoặc `'HUY'` $\rightarrow$ Giữ nguyên tại bảng `small_trees` làm dữ liệu lịch sử chỉ đọc (`Read-Only Archive`), không chuyển sang hàng đợi mới.

---

## 3. Các Chốt chặn Bất biến An toàn (Safety Invariants `INV-01` $\rightarrow$ `INV-08`)

1. **`INV-01` (No Chaining Before Anchoring):** Cấm tạo lô 5L mới trỏ vào bất kỳ nút tạm nào của một `proposals` chưa đạt trạng thái `APPROVED` (`400 UNANCHORED_CHAINING_FORBIDDEN`).
2. **`INV-02` (Unanchored Grant & Quota Enforcement):** Khi `lot_mode === 'UNANCHORED'` (không phải `CLAN_SETUP`), Backend bắt buộc kiểm tra `unanchored_grant.enabled === true`, `unanchored_grant.expires_at > NOW()`, và số lượng `proposals` có `lot_mode = 'UNANCHORED'` đang ở trạng thái mở (`DRAFT`, `SUBMITTED_PLAN`, `NEEDS_REVISION_PLAN`, `PLAN_APPROVED`, `SUBMITTED_RESULT`, `NEEDS_REVISION_RESULT`) nhỏ hơn `unanchored_grant.max_open_lots` (`403 UNANCHORED_GRANT_REQUIRED` hoặc `409 UNANCHORED_QUOTA_EXCEEDED`).
3. **`INV-03` (Proxy Anchored-Only):** `declaration_mode === 'PROXY'` bắt buộc đi kèm `lot_mode === 'ANCHORED'` (`400 UNANCHORED_PROXY_FORBIDDEN`).
4. **`INV-04` (Adaptive Gate 1 -> Gate 2 Auto-Advance):** Khi Cửa 1 duyệt khung (`POST /api/mfo/plans/:id/approve`), Backend đặt `gate1.plan_ok = true`. Nếu `line0` và 100% `nodes` đã có `is_concretized === true`, Backend tự động chuyển `status` sang `'SUBMITTED_RESULT'`; ngược lại chuyển sang `'PLAN_APPROVED'` để EU bổ sung chi tiết.
5. **`INV-05` (Gate 2 Concretization Completeness):** Endpoint `POST /api/mfo/plans/:id/result` và `POST /api/mfo/plans/:id/result/approve` chặn ngay `422 INCOMPLETE_SKELETON_NODES` nếu còn bất kỳ nút nào chưa đủ thông tin định danh.
6. **`INV-06` (Early DFS Cycle Check at Gate 1):** Khi Cửa 1 đề xuất `proposedAnchorMemberId` (hoặc duyệt lô `ANCHORED`), chạy ngay `DFS Cycle Detector` trên đồ thị hợp nhất giả định (`409 CYCLE_DETECTED_EARLY`).
7. **`INV-07` (Anchor Override Justification at Gate 2):** Tại Cửa 2 (`result/approve`), nếu `gate1.proposed_anchor_member_id` đã có và `resolvedAnchorMemberId !== gate1.proposed_anchor_member_id`, bắt buộc nhập `anchorOverrideNote` $\ge 15$ ký tự (`400 ANCHOR_OVERRIDE_REASON_REQUIRED`).
8. **`INV-08` (Layer-2 Assertions Preservation):** Khi ghi nhận lên Cây Chính và chạy `BFS GenerationRecomputation`, tuyệt đối không sửa/xóa các bản ghi `member_generation_assertions` (Tầng 2) đã tồn tại.

---

## 4. Hợp đồng API Chuẩn (REST API Contract Specification)

### 4.1 `POST /api/mfo/plans/draft` & `POST /api/mfo/plans` (Adaptive 5L Submit)
* **Request Body:**
  ```json
  {
    "ticket_id": "optional-uuid",
    "lot_mode": "ANCHORED | UNANCHORED | CLAN_SETUP",
    "declaration_mode": "SELF | PROXY",
    "lot_title": "Nhánh Cụ Lê Văn X",
    "source_citation": "Gia phả chi Ất 1998",
    "line0": {
      "selection_type": "BOOK_MEMBER | NEED_IDENTIFICATION",
      "origin_member_id": "uuid-or-null",
      "is_concretized": true,
      "concretized_data": { "full_name": "Cụ Lê Văn X", "gender": "NAM", "is_alive": false, "birth_year": 1910 }
    },
    "nodes": [
      {
        "temp_node_id": "node-1",
        "line": 1,
        "relation_type": "CHILD",
        "parent_temp_id": "line-0",
        "is_concretized": false,
        "concretized_data": null
      }
    ]
  }
  ```

### 4.2 `POST /api/mfo/plans/:id/approve` (Cửa 1: Duyệt Khung Ý đồ + Đề xuất Neo + Early Cycle Check)
* **Phân quyền:** `ELDER`, `BRANCH_HEAD` (`TRUONG_CHI`, `TRUONG_HO`...), `CLAN_ADMIN`, `SYSTEM_ADMIN`.
* **Request Body:**
  ```json
  {
    "adminNote": "Khung 3 đời hợp lý, đúng vai vế chi Ất.",
    "proposedAnchorMemberId": "optional-uuid-suggested-by-gate1"
  }
  ```

### 4.3 `POST /api/mfo/plans/:id/result` (Cửa 2: Nộp Chi tiết Nút & Cảnh báo Reuse EM)
* **Phân quyền:** Chủ sở hữu phiếu (`requester_user_id === currentUser.id`).
* **Validation:** Kiểm tra 100% nút (`line0` + `nodes`) đã có `is_concretized === true` (`422 INCOMPLETE_SKELETON_NODES`) và ghi nhận danh sách `reused_existing_members`.

### 4.4 `POST /api/mfo/plans/:id/result/approve` (Cửa 2: Chốt Điểm neo, Duyệt Chi tiết & Ghi Cây Chính)
* **Phân quyền:** `CLAN_ADMIN`, `SYSTEM_ADMIN`.
* **Request Body:**
  ```json
  {
    "adminNote": "Phê duyệt ghi nhận nhánh Cụ Lê Văn X vào Cây Chính.",
    "resolvedAnchorMemberId": "required-uuid-if-UNANCHORED",
    "anchorRelationType": "AS_CHILD_OF_ANCHOR | AS_SPOUSE_OF_ANCHOR | AS_SIBLING_OF_ANCHOR | SAME_PERSON_AS_ANCHOR",
    "parentRole": "FATHER | MOTHER",
    "anchorOverrideNote": "Bắt buộc >= 15 ký tự nếu khác proposedAnchorMemberId"
  }
  ```

### 4.5 `POST /api/mfo/grants/unanchored` (Cấp & Thu hồi `UNANCHORED_GRANT`)
* **Phân quyền:** `CLAN_ADMIN`, `SYSTEM_ADMIN`.
* **Request Body:**
  ```json
  {
    "targetUserId": "uuid",
    "enabled": true,
    "maxOpenLots": 2,
    "durationDays": 14
  }
  ```

### 4.6 `POST /api/entity-resolution/merge` (Hợp nhất Hồ sơ Trùng kèm Bằng chứng Cửa 1)
* Giữ nguyên hợp đồng chuẩn: bắt buộc `gate1Confirmed: true` và `gate1Note.trim().length >= 15` lưu `audit_log`.

---

## 5. Sơ đồ Tuần tự Kỹ thuật (Sequence Diagram: Adaptive Two-Gate & Anchor-on-Approve)

```mermaid
sequenceDiagram
    actor EU as Thành viên (EEU)
    actor G1 as Trưởng chi / Elder (Cửa 1)
    actor G2 as CLAN_ADMIN (Cửa 2)
    participant API as Backend MFO Service
    participant DB as PostgreSQL (Prisma ACID)

    EU->>API: POST /api/mfo/plans (lot_mode=UNANCHORED, khung + chi tiết nếu có)
    API->>DB: Kiểm tra UNANCHORED_GRANT (hạn mức & expires_at) -> Lưu SUBMITTED_PLAN
    API-->>EU: 201 Created (proposalId)

    G1->>API: POST /api/mfo/plans/:id/approve (proposedAnchorMemberId, note)
    API->>DB: Chạy Early DFS Cycle Check với proposedAnchorMemberId
    alt EU đã điền đủ 100% chi tiết từ đầu (Adaptive)
        API->>DB: Cập nhật gate1.plan_ok=true & status=SUBMITTED_RESULT
    else Chưa điền đủ chi tiết
        API->>DB: Cập nhật gate1.plan_ok=true & status=PLAN_APPROVED
        EU->>API: POST /api/mfo/plans/:id/result (100% nodes concretized + reused_existing_members)
        API->>DB: Cập nhật status=SUBMITTED_RESULT
    end

    G2->>API: POST /api/mfo/plans/:id/result/approve (resolvedAnchorMemberId, anchorRelationType)
    API->>DB: BEGIN TRANSACTION + pg_advisory_xact_lock(tenant_id)
    API->>DB: Kiểm tra 100% nút đủ thông tin, Override Note & DFS Cycle Check
    API->>DB: Ghi members, parentages/marriages, USER_CONTRIBUTION & BFS GenerationRecomputation
    API->>DB: Cập nhật status=APPROVED & COMMIT
    API-->>G2: 200 OK (Ghi sổ thành công)
```

---

## 6. Rủi ro & Quy ước Triển khai (Risks & Implementation Conventions)

1. **Cấu hình động hạn mức `max_open_lots` (Mặc định = `2`):**
   * Tham số `defaultMaxOpenLots = 2` phải được lưu trong `system_configs` (`MFO_UNANCHORED_GRANT_DEFAULTS`) và cho phép ghi đè trên từng bản ghi cấp quyền `UNANCHORED_GRANT` của từng user, tuyệt đối không hard-code trong logic nghiệp vụ.
2. **Kiểm soát vòng đời & Xử lý hết hạn `UNANCHORED_GRANT`:**
   * Thời hạn cấp quyền giới hạn từ `7` đến `30` ngày (`minDurationDays = 7`, `maxDurationDays = 30`).
   * Background worker kiểm tra định kỳ các `UNANCHORED_GRANT` đã quá `expires_at`: tự động chuyển các lô đang ở `DRAFT` sang `CANCELLED` (`reason = 'GRANT_EXPIRED'`), đồng thời giữ nguyên các lô đã nộp (`SUBMITTED_PLAN`, `PLAN_APPROVED`, `SUBMITTED_RESULT`) để Cửa 1/Cửa 2 hoàn tất xét duyệt.
3. **Tách bạch dữ liệu hiển thị Cửa 1 vs Cửa 2 trong chế độ Adaptive:**
   * API lấy chi tiết phiếu cho Cửa 1 chỉ cần tập trung trả về cấu trúc khung quan hệ (`line0`, `nodes[].relation_type`, `nodes[].line`) và đề xuất điểm neo; API duyệt Cửa 1 (`POST /api/mfo/plans/:id/approve`) tuyệt đối không chạm vào `gate2.result_ok`.

---

## 7. Tiêu chí Nghiệm thu & Chốt chặn Kiểm thử (Acceptance Criteria & QA Gates)

| Mã QA | Kịch bản kiểm thử | Điều kiện đạt chuẩn (Pass Criteria) |
| :--- | :--- | :--- |
| **QA-V3-01** | EU nhập đủ 100% khung + chi tiết từ đầu và trình duyệt (Adaptive) | Cửa 1 duyệt khung xong, phiếu tự động chuyển thẳng sang `SUBMITTED_RESULT` mà EU không cần thao tác lại. |
| **QA-V3-02** | EU chỉ vẽ khung ở Cửa 1 và trình Cửa 2 khi còn 1 nút trống | API chặn ngay với HTTP `422 INCOMPLETE_SKELETON_NODES` (`INV-05`). |
| **QA-V3-03** | Cố tình tạo lô 5L nối vào nút của một lô `UNANCHORED` chưa duyệt | API chặn ngay với HTTP `400 UNANCHORED_CHAINING_FORBIDDEN` (`INV-01`). |
| **QA-V3-04** | EEU có `UNANCHORED_GRANT` (`max_open_lots = 2`) tạo lô thứ 3 khi 2 lô trước đang mở | API chặn ngay với HTTP `409 UNANCHORED_QUOTA_EXCEEDED` (`INV-02`). |
| **QA-V3-05** | `UNANCHORED_GRANT` hết hạn (`expires_at < NOW()`) | Worker tự chuyển lô `DRAFT` thành `CANCELLED (GRANT_EXPIRED)` và giữ nguyên lô `SUBMITTED_*` chờ duyệt. |
| **QA-V3-06** | Cửa 1 đề xuất điểm neo tạo vòng lặp huyết thống | Early DFS Cycle Check chặn ngay tại Cửa 1 với HTTP `409 CYCLE_DETECTED_EARLY` (`INV-06`). |
| **QA-V3-07** | Cửa 2 chọn điểm neo khác đề xuất Cửa 1 mà không có giải trình $\ge 15$ ký tự | API chặn ngay với HTTP `400 ANCHOR_OVERRIDE_REASON_REQUIRED` (`INV-07`). |

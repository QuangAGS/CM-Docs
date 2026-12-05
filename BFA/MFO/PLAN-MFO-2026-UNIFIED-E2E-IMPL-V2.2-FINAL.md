# KẾ HOẠCH TRIỂN KHAI HỢP NHẤT E2E: RP/OP ONBOARDING ↔ SINGLE 5L PIPELINE & PROVISIONAL CLUSTERS (v2.2)

**Mã tài liệu:** `PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.2`  
**Phiên bản:** `2.2.0-UNIFIED-IMPL-APPROVED`  
**Ngày cập nhật:** `2026-12-05`  
**Kế thừa & Thay thế:** `PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.1-FROZEN`  

**Căn cứ pháp lý & kỹ thuật (Bộ 3 SSOT đồng bộ):**
1. `ARCH-SPEC-RBAC-REBAC-2026-V1.3` — Phân quyền 4 tầng (`member_offices`), Sở hữu dữ liệu (`members.created_by_member_id`), Ủy quyền đa miền (`profile_edit_grants`) & Người được ủy quyền không chức danh (`MX`).
2. `FTDI-PRACTICAL-SPEC-1.0.5` — Family Tree Core Engine (`parentages`, `sources`, `citations`, `evidence_links`, `SelectionPolicy` theo Tier & `GENERATION_RECOMPUTE`).
3. `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.2` — Đặc tả nghiệp vụ & kiến trúc Unified 5L Pipeline, Khai báo cuốn chiếu `ANCHORED_SUBTREE` (> 5L) và Kho cụm dự bị `provisional_trees`.

---

## 1. TỔNG QUAN KIẾN TRÚC & LUỒNG NGHIỆP VỤ E2E (V2.2)

Tài liệu này quy định thiết kế kỹ thuật chi tiết và lộ trình triển khai hợp nhất quy trình **Đăng ký & Gia nhập Dòng họ (RP/OP Onboarding)** với **Đường ống Khai báo Phả hệ Cửa sổ 5 Đời (Single 5L Pipeline - MFO)**, **Kho Cụm Phả hệ Dự bị (`provisional_trees`)** và **Lõi Dữ liệu Phả hệ (`parentages` + `citations`)**.

### Sơ đồ Luồng Nghiệp vụ Hợp nhất (BPMN 2.0 Swimlane — V2.2)

```mermaid
flowchart TD
    %% Styles
    classDef eu fill:#1e3a8a,stroke:#172554,stroke-width:2px,color:#ffffff
    classDef elder fill:#0d9488,stroke:#115e59,stroke-width:2px,color:#ffffff
    classDef admin fill:#d97706,stroke:#78350f,stroke-width:2px,color:#ffffff
    classDef sys fill:#334155,stroke:#0f172a,stroke-width:2px,color:#f8fafc,stroke-dasharray: 5 5
    classDef gate fill:#fef08a,stroke:#ca8a04,stroke-width:2px,color:#854d0e,font-weight:bold
    classDef store fill:#4c1d95,stroke:#2e1065,stroke-width:2px,color:#ffffff

    subgraph EU ["1. END USER (NEW EU / EEU / MX / TRƯỞNG CHI)"]
        U1([Bắt đầu RP/OP hoặc Mở MFO]):::eu --> U2[Điền Form RAP: SP-CORE & SP-EXTENDED]:::eu
        U2 --> U3[Gửi hồ sơ Onboarding Case]:::eu
        U3 -. Chờ duyệt .-> U4[Truy cập OpMfoPlanPage]:::eu
        U4 --> U5[Khởi tạo Lô MFO theo 1 trong 5 Seed Modes]:::eu
        U5 --> U6{Chế độ có EP hay UN_EP?}:::gate
        U6 -- Đã có EP --> U7[Vẽ 5L từ EP / Cuốn chiếu > 5L]:::eu
        U6 -- UN_EP --> U8[Vẽ cụm 5L vào provisional_tree_nodes + Gắn hint đối chiếu]:::eu
        U7 --> U9[Nộp Lô MFO]:::eu
        U8 --> U9
    end

    subgraph SYS_AUTH ["2. ONBOARDING, DEDUP & AUTHORITY SCOPE SERVICE"]
        S1[(Lưu rap_seed vào onboarding_cases.metadata)]:::sys
        S2{Deduplication Score >= 75?}:::gate
        S3[Gắn cờ cảnh báo trùng lặp]:::sys
        A1[Admin duyệt DA_DUYET - DB Transaction]:::admin
        S4[(Ghi user_member_links.approved_ep_member_id)]:::sys
        S5[(Cấp profile_edit_grants + Tạo Source DELEGATED_INFORMANT cho MX)]:::sys
        S6[AuthorityScopeService: Resolve 5 Seed Modes & AllowedScope]:::sys

        U3 --> S1 --> S2
        S2 -- Có --> S3 --> A1
        S2 -- Không --> A1
        A1 --> S4 --> S5 --> S6
        U4 --> S6 --> U5
    end

    subgraph GATE1 ["3. CỬA 1 (TRƯỞNG CHI / BAN BIÊN SOẠN)"]
        G1_ROUTE{CLAN_SETUP hoặc Trưởng chi tự khai?}:::gate
        G1_BYPASS[Bypass Gate 1: plan_ok = true + Early Cycle Check]:::sys
        E1[Cửa 1: Thẩm định theo Cây Chi + Submitter Provenance Badge]:::elder
        G1_DECIDE{Đạt Cửa 1 & Loại lô?}:::gate
        STORE_PROV[(Lưu Kho provisional_trees: status = VERIFIED_CLUSTER\nKHÔNG làm phiền Cửa 2)]:::store
        ATTACH_EP[Khi tìm thấy EP: Gắn resolved_anchor_member_id -> READY_FOR_GATE2]:::elder

        U9 --> G1_ROUTE
        G1_ROUTE -- Có --> G1_BYPASS --> E2
        G1_ROUTE -- Không --> E1 --> G1_DECIDE
        G1_DECIDE -- Trả lại --> U7
        G1_DECIDE -- Đạt & Là UN_EP --> STORE_PROV
        STORE_PROV -. Khi xác định rõ EP .-> ATTACH_EP --> E2
        G1_DECIDE -- Đạt & Đã có EP --> E2
    end

    subgraph GATE2 ["4. CỬA 2 & GHI SỔ CÂY CHÍNH (TRƯỞNG HỌ / BAN BIÊN SOẠN)"]
        E2[Cửa 2: Kiểm tra Maker != Checker & Chốt Solid Box EP]:::admin
        G2_DECIDE{Đạt Cửa 2?}:::gate
        E3[POST /plans/:id/result/return-to-gate1]:::admin
        M6[(ACID Transaction + Advisory Lock:\n1. Ghi members với created_by_member_id = submitter\n2. Sinh Citation từ default_source_id của MX\n3. Ghi parentages + evidence_links\n4. Update provisional_trees = MERGED + GENERATION_RECOMPUTE)]:::sys

        E2 --> G2_DECIDE
        G2_DECIDE -- Sai điểm neo --> E3
        E3 -. Reset plan_ok = false, giữ Dotted Box .-> E1
        G2_DECIDE -- Đạt --> M6
    end
```

---

## 2. GAP ANALYSIS & DANH MỤC TÁC ĐỘNG SOURCE CODE (CẬP NHẬT V2.2)

| Hạng mục | Hiện trạng (`V2.1`) | Hành động (`V2.2`) | Module / File liên quan |
| :--- | :--- | :--- | :--- |
| **Schema RBAC V1.3 + Provisional Trees** | Chưa có FK trên `member_offices`, `profile_edit_grants`, chưa có `provisional_trees` | **Migration Mới** | `prisma/schema.prisma`, `prisma/migrations/*` |
| **Tầng Giải quyền Tập trung** | Kiểm tra quyền phân tán qua `users.role` / `members.role` | **Tạo mới (Core)** | `src/modules/authority/authority-scope.service.js` |
| **Lưu trữ `rap_seed` & Dedup $\ge 75$** | Cấu trúc cơ bản từ V2.1 | **Giữ & Đồng bộ** | `src/modules/onboarding/*`, `deduplication.service.js` |
| **Duyệt RP/OP + Grant + Source MX** | Ghi `source_onboarding_case_id` vào JSON `metadata` | **Patch** | `src/modules/auth/auth.service.js` (ghi `approved_ep_member_id`, cấp grant & tạo `sources` cho `MX`) |
| **API `seed-context` (5 Modes)** | Chỉ hỗ trợ 4 chế độ (`UN_EP`, `EP_LOCKED`, `CLAN_SETUP`, `MANUAL`) | **Patch** | `src/modules/mfo/mfo.seed.js`, `mfo.controller.js` |
| **Kho Cụm Dự Bị (`provisional_trees`)** | Chưa tồn tại; đẩy mọi `UN_EP` lên Cửa 2 | **Tạo mới** | `src/modules/mfo/provisional-tree.service.js`, `mfo.routes.js` |
| **Bypass Gate 1 cho Trưởng chi** | Chỉ `CLAN_SETUP` mới Auto-Pass Gate 1 | **Patch** | `src/modules/mfo/definitions/mfoPlanProcess.definition.js` |
| **Gate 2 Mutation (`parentages` + `Citation`)** | Chỉ ghi `members` + `father_id`/`mother_id` legacy | **Patch** | `src/modules/mfo/mfo.service.js` (`executeGate2DbMutation`) |
| **API `return-to-gate1`** | Đã thiết kế ở V2.1 | **Giữ & Tích hợp** | `mfo.controller.js`, `mfoPlanProcess.definition.js` |
| **FE: Canvas 5L Cuốn chiếu & Tìm kiếm** | Chưa lọc theo `AllowedScope(EU)` & chưa tìm trên `VERIFIED_CLUSTER` | **Patch** | `OpMfoPlanPage.jsx`, `OpMemberSearchPage.jsx`, `AdminMfoPlanPage.jsx` |

---

## 3. ĐẶC TẢ KỸ THUẬT BẮT BUỘC (TECHNICAL SPECIFICATIONS V2.2)

### 3.1 Data Contracts (SSOT)

#### A. Response của `GET /api/mfo/plans/seed-context` (Mở rộng 5 Modes)

```json
{
  "ok": true,
  "mode": "NEW_EU_EP_LOCKED | NEW_EU_UN_EP | EEU_ANCHORED | ANCHORED_SUBTREE | MULTI_CLUSTER_UN_EP | CLAN_SETUP",
  "auto_pass_gate1": false,
  "drawing_direction": "TOP_DOWN_ONLY | BIDIRECTIONAL_5L",
  "allow_iterative_subtree": false,
  "locked_anchor_member": {
    "id": "uuid | null",
    "full_name": "string | null",
    "generation": 4,
    "branch_id": "uuid | null",
    "can_edit_anchor": false
  },
  "allowed_root_ids": ["uuid"],
  "active_grant": {
    "id": "uuid | null",
    "scope": "SUBTREE_EXPAND | UNANCHORED_5L | null",
    "quota": 1,
    "used_count": 0,
    "default_source_id": "uuid | null"
  },
  "verified_provisional_clusters": [
    {
      "id": "uuid",
      "code": "CLU-2026-001",
      "title": "string",
      "node_count": 12
    }
  ],
  "line0_prefill": {
    "full_name": "string | null",
    "lot_title": "string | null",
    "source_citation": "string | null"
  },
  "seed_available": true,
  "seed_consumed": false
}
```

#### B. Contract Xác nhận Lưu Kho Cụm Dự Bị (`POST /api/provisional-trees/:id/verify-gate1`)

```json
{
  "proposed_anchor_member_id": "uuid | null",
  "proposed_anchor_relation": "CON_CUA | CHAU_NOI_CUA | null",
  "review_note": "Đã đối chiếu phả liệu chi 2, tư liệu xác thực, lưu kho chờ tìm mắt xích đời 4."
}
```
* **Hành vi:** Chuyển `provisional_trees.status` từ `SUBMITTED_GATE1` sang `VERIFIED_CLUSTER`. **Không tạo phiếu chờ Cửa 2**. Nếu có `grant_id`, tăng `used_count = used_count + 1`.

#### C. Contract Chốt Điểm Neo để Đẩy Lên Cửa 2 (`POST /api/provisional-trees/:id/attach-anchor`)

```json
{
  "resolved_anchor_member_id": "uuid (bắt buộc — Solid Box trên Cây Chính)",
  "anchor_relation": "CON_CUA | CHAU_NOI_CUA",
  "target_branch_id": "uuid | null",
  "note": "Đã tìm thấy mộ bia xác nhận nối vào cụ Nguyễn Văn B (Đời 4)."
}
```
* **Hành vi:** Chuyển `provisional_trees.status` sang `READY_FOR_GATE2` và đưa vào hàng đợi Cửa 2.

---

### 3.2 Quản lý Giao dịch (Transaction) & Đồng thời (Concurrency)

1. **Transaction khi Duyệt RP/OP (`DA_DUYET`) & Cấp quyền `MX`:**
   * Bọc trong 1 DB Transaction duy nhất:
     1. Cập nhật `onboarding_cases.status = 'DA_DUYET'` và `user_member_links.status = 'DA_DUYET'`.
     2. Nếu duyệt với điểm neo `EP1`/`EP2`: ghi thẳng `user_member_links.approved_ep_member_id = epMemberId`.
     3. Nếu Admin chọn cấp grant (`UNANCHORED_5L` hoặc `SUBTREE_EXPAND` cho `MX`):
        * Tạo bản ghi `sources` (`source_type = 'DELEGATED_INFORMANT'`, `title = 'Khai báo ủy quyền của ' + member.full_name`, `created_by = user.id`).
        * Tạo bản ghi `profile_edit_grants` (`status = 'HIEU_LUC'`, `default_source_id = source.id`, `quota = payload.quota`).
     4. Ghi `audit_logs` & `business_process_logs`.

2. **One-Time Seed Consumption (Chống Race Condition):**
   * Giữ nguyên cơ chế SQL nguyên tử từ V2.1 (`UPDATE onboarding_cases ... WHERE (metadata->'rap_seed'->>'consumed_by_proposal_id') IS NULL`). Nếu `rowCount === 0`, ghi log cảnh báo và tạo lô bình thường.

3. **ACID Transaction + Advisory Lock tại Cửa 2 (`executeGate2DbMutation`):**
   * Mở transaction với `SELECT pg_advisory_xact_lock(hashtext('topology:' || tenant_id))` (`lock_timeout = '3s'`).
   * **Guard 1 (Chống tự duyệt — `Maker != Checker`):** Kiểm tra nếu trong `tenant_id` tồn tại thành viên khác giữ quyền Cửa 2 (`TRUONG_HO`, `TRUONG_TOC`, `CLAN_ADMIN`), cấm `submitter_user_id === approver_user_id`. Nếu chỉ có duy nhất 1 người giữ quyền Cửa 2, cho phép tự duyệt nhưng bắt buộc có `review_note` ($\ge 10$ ký tự) và ghi cờ `self_approved: true` vào `business_process_logs`.
   * **Guard 2 (Chống ghi sổ mồ côi):** Nếu nguồn từ `provisional_trees` hoặc `UN_EP` mà `resolved_anchor_member_id IS NULL` $\rightarrow$ ném lỗi `HTTP 422: UNANCHORED_COMMIT_FORBIDDEN`.
   * **Guard 3 (Cycle Detection Fail-Closed):** Chạy kiểm tra chu trình đồ thị trước khi ghi; bất kỳ kết quả nào khác `ACYCLIC_CONFIRMED` đều rollback transaction.
   * **Mutation đồng bộ 3 lớp (RBAC V1.3 + FTDI v1.0.5):**
     1. Insert/Update `members` với **`created_by_member_id = submitter.member_id`** (và đồng bộ tạm `father_id` / `mother_id` legacy).
     2. Xác định `sourceId` (lấy `grant.default_source_id` nếu là `MX`, hoặc `Source` `SELF_REPORTED` của người khai) $\rightarrow$ Insert `citations` (`locator = 'MFO_TICKET::' + ticketId`).
     3. Insert toàn bộ quan hệ cha–con vào `parentages` (`relationship_type`, `review_status = 'ACCEPTED'`, `is_selected_for_lineage = true`, `primary_citation_id = citation.id`) và insert `evidence_links` (`relation_role = 'supports'`).
     4. Nếu xuất phát từ `provisional_trees`: cập nhật `materialized_member_id` trên từng `provisional_tree_nodes`, cập nhật `provisional_trees.status = 'MERGED'`, và gọi `GENERATION_RECOMPUTE` để tính lại số đời chuẩn cho toàn bộ cụm.

---

### 3.3 Quy tắc Tìm kiếm, Kế thừa & Vòng đời Grant (`AuthorityScopeService`)

1. **Giới hạn phạm vi Tìm kiếm (`GET /api/members` & `GET /api/provisional-trees/search`):**
   * **EU thường (`New EU` / `EEU`):** Chỉ trả về các thành viên thuộc `AllowedScope(EU)` = `{eu.member_id, approved_ep_member_id}` $\cup$ `{m | m.created_by_member_id = eu.member_id}` $\cup$ `ActiveGrants`. Khi vẽ `UN_EP` được tìm kiếm thông tin định danh tối giản trên Cây Chính để gắn `hint_main_member_id`.
   * **`MX` (`quota > 1 / NULL`) / `TRUONG_CHI` / `TRUONG_HO` / `BIEN_SOAN`:** Được tìm kiếm trên toàn bộ Cây Chính thuộc phạm vi quản lý và tìm đối chiếu trên các cụm `provisional_trees` có `status = 'VERIFIED_CLUSTER'`.
2. **Fallback Kế thừa khi người tạo qua đời (`resolveEffectiveOwner`):**
   * Khi `creator.is_alive === false` hoặc tài khoản `users` liên kết bị khóa/xóa (`deleted_at IS NOT NULL OR status IN ('BI_KHOA', 'BI_CAM')`), quyền quản trị nhánh do người đó tạo tự động kế thừa cho `TRUONG_CHI` đương nhiệm của `member.branch_id` (hoặc `TRUONG_HO` nếu chi chưa có trưởng chi), mà **không ghi đè** cột lịch sử `members.created_by_member_id`.
3. **Grant hết hạn hoặc bị thu hồi giữa chừng:**
   * Nếu phiếu đang ở `DRAFT` $\rightarrow$ khóa nút Lưu và Nộp.
   * Nếu phiếu đã ở `SUBMITTED` / `SUBMITTED_GATE1` / `UNDER_REVIEW` $\rightarrow$ giữ nguyên hàng đợi thẩm định để không làm mất công sức người khai.

---

## 4. LỘ TRÌNH TRIỂN KHAI THEO LÁT CẮT DỌC (VERTICAL SLICES — V2.2)

### Lát 0: Nền tảng Schema Migration & `AuthorityScopeService` (Mới)
* **Mục tiêu:** Cập nhật cơ sở dữ liệu theo `RBAC V1.3` + `MFO V2.2` và xây dựng bộ máy giải quyền trung tâm.
* **Phạm vi công việc:**
  1. Cập nhật `prisma/schema.prisma`:
     * Thêm FK relations & mở rộng enum `member_office_code`, `profile_grant_scope` (thêm `default_source_id`, `quota`, `used_count`).
     * Thêm `approved_ep_member_id` trên `user_member_links` và index `idx_members_tenant_creator_member`.
     * Tạo 2 bảng mới `provisional_trees` và `provisional_tree_nodes` kèm enum `provisional_tree_status`.
  2. Chạy script backfill `members.role != 'THANH_VIEN'` $\rightarrow$ `member_offices` (duy trì dual-write 7 ngày trước khi drop `members.role`).
  3. Xây dựng `AuthorityScopeService` (`resolveMfoSeedContext`, `resolveAllowedMemberScope`, `resolveEffectiveOwner`, `assertCanApproveGate2`).

### Lát 1: RP/OP Approval, Deduplication & Khởi tạo Source cho `MX`
* **Mục tiêu:** Thu thập dữ liệu hạt giống, kiểm soát trùng lặp $\ge 75$ điểm, cấp grant và tự động tạo `Source` (`DELEGATED_INFORMANT`) cho `MX`.
* **Phạm vi công việc:**
  1. Cập nhật Form RAP phân tầng `SP-CORE` / `SP-EXTENDED` và lưu `rap_seed`.
  2. Xây dựng `deduplication.service.js` và chặn `HTTP 422` khi `dedup_score >= 75` mà thiếu `confirm_distinct_person`.
  3. Cập nhật API duyệt RP/OP (DB Transaction): ghi `approved_ep_member_id`, cấp `profile_edit_grants` và tự động sinh bản ghi `sources` gắn vào `default_source_id`.

### Lát 2: MFO 5-Mode Canvas, Cuốn chiếu > 5L & Kho Cụm Dự Bị
* **Mục tiêu:** Vận hành trơn tru cả 5 chế độ khởi tạo Canvas, cho phép khai cuốn chiếu > 5L và lưu kho `provisional_trees` qua Cửa 1 mà không làm phiền Cửa 2.
* **Phạm vi công việc:**
  1. Nâng cấp `GET /api/mfo/plans/seed-context` trả về đủ 5 chế độ + `allowed_root_ids` + `verified_provisional_clusters`.
  2. Cập nhật `OpMfoPlanPage.jsx` và `OpMemberSearchPage.jsx`:
     * Khóa Đời 0 & khóa Sửa thông tin gốc của `EP` trong chế độ `NEW_EU_EP_LOCKED`.
     * Cho phép chọn hậu duệ trong nhánh `EP` làm Đời 0 mới để khai cuốn chiếu > 5L trong chế độ `ANCHORED_SUBTREE`.
     * Cho phép tìm kiếm đối chiếu trên Cây Chính & Kho Cụm Dự Bị `VERIFIED_CLUSTER` khi vẽ `UN_EP`.
  3. Xây dựng `provisional-tree.service.js` và API `POST /api/provisional-trees/:id/verify-gate1` (Cửa 1 duyệt lưu kho `VERIFIED_CLUSTER`).
  4. Cập nhật `mfoPlanProcess.definition.js`: Kích hoạt **Bypass Gate 1** cho cả `CLAN_SETUP` lẫn `TRUONG_CHI` khai báo nhánh của chính chi mình (vẫn chạy `Early Cycle Check`).

### Lát 3: Gate 2 Commit (`parentages` + `Citation`), Ghép cụm & Return Loop
* **Mục tiêu:** Hoàn thiện giao dịch Cửa 2 đồng bộ `FTDI v1.0.5`, vòng lặp trả về Cửa 1 và kiểm thử nghiệm thu toàn diện.
* **Phạm vi công việc:**
  1. Xây dựng API `POST /api/provisional-trees/:id/attach-anchor` (`READY_FOR_GATE2`) và `POST /api/mfo/plans/:id/result/return-to-gate1`.
  2. Nâng cấp `executeGate2DbMutation` trong `mfo.service.js`: kiểm tra `Maker != Checker`, ghi `created_by_member_id`, sinh `Citation` từ `MX`, ghi `parentages` + `evidence_links`, hợp nhất `provisional_trees` (`MERGED`) và chạy `GENERATION_RECOMPUTE`.
  3. Cập nhật giao diện `AdminMfoPlanPage.jsx`: hiển thị **Submitter Provenance Badge**, nút *"Lưu Kho Cụm Dự Bị"* tại Cửa 1, nút *"Chốt Solid Box & Ghi sổ"* và *"Trả về Cửa 1"* tại Cửa 2.

---

## 5. MA TRẬN TIÊU CHÍ NGHIỆM THU (QA ACCEPTANCE CRITERIA — V2.2)

| Mã Kịch bản | Tên Kịch bản | Điều kiện đầu vào | Kết quả mong đợi (Expected Result) |
| :--- | :--- | :--- | :--- |
| **QA-E2E-05** | Luồng Join Clan `EP_LOCKED` & Giới hạn `created_by_member_id` | New EU được duyệt với `EP1 = M_B` (do Admin tạo). EU mở Canvas & trang Tìm kiếm. | Đời 0 khóa cứng vào `M_B`; EU được tạo mẹ/anh em đi xuống từ `M_B` nhưng bị khóa nút Sửa thông tin gốc của `M_B`; tìm kiếm chỉ trả về `AllowedScope(EU)`. |
| **QA-E2E-06** | Luồng lập mới dòng họ (`CLAN_SETUP`) & Trưởng chi tự khai | User gửi RAP `CLAN_SETUP` hoặc `TRUONG_CHI` nộp phiếu `ANCHORED_SUBTREE` của chi mình. | Hệ thống chạy `Early Cycle Check` hợp lệ, **Bypass Gate 1** (`plan_ok = true`) và chuyển thẳng sang hàng đợi Cửa 2. |
| **QA-E2E-09** | Chặn trùng lặp $\ge 75$ điểm khi duyệt RP/OP | Hồ sơ mới có `sp_core` trùng khớp $\ge 75$ điểm với thành viên đã có trên cây. | Nút Phê duyệt bị khóa trên UI; gọi thẳng API bị chặn `HTTP 422` nếu thiếu `confirm_distinct_person: true`. |
| **QA-E2E-11** | Trả ngược lô từ Cửa 2 về Cửa 1 (`return-to-gate1`) | Lô đang ở Cửa 2 (`plan_ok = true`), Trưởng họ phát hiện sai điểm neo Dotted Box. | Gọi API thành công; `plan_ok` reset về `false`, lô quay lại Cửa 1, lý do trả về được lưu và `proposed_anchor_member_id` vẫn giữ nguyên. |
| **QA-E2E-12** | Chống tiêu thụ Seed 2 lần (Concurrency & Replay) | User mở 2 tab tạo lô đồng thời hoặc tạo lô thứ 2 sau khi đã tạo lô đầu tiên. | Chỉ lô đầu tiên (`rowCount = 1`) gắn seed; tab còn lại (`rowCount = 0`) ghi log cảnh báo và tạo lô bình thường không gắn seed. |
| **QA-E2E-13** | Kho Cụm Dự Bị (`provisional_trees`) không làm phiền Cửa 2 | `MX` có grant `UNANCHORED_5L` (`quota = NULL`) nộp 2 cụm rời rạc của dòng họ "lỗ chỗ". | Cửa 1 duyệt lưu kho `VERIFIED_CLUSTER`; **Cửa 2 không hiển thị 2 cụm này** và bảng `members` sạch 100%. Chỉ khi gắn `resolved_anchor_member_id` mới lên Cửa 2 và hợp nhất (`MERGED`). |
| **QA-E2E-14** | Khai báo cuốn chiếu > 5L & Tự động sinh `Citation` cho `MX` | `MX` có grant `SUBTREE_EXPAND` khai Đợt 1 (Đời 0..4) và Đợt 2 (Đời 4..8) từ `EP_Chi2`. | Đợt 2 cho phép chọn hậu duệ Đời 4 làm Đời 0 mới; sau Cửa 2, toàn bộ `parentages` mới đều có `primary_citation_id` trỏ tới `Source` (`DELEGATED_INFORMANT`) của `MX`. |
| **QA-E2E-15** | Kiểm soát chéo `Maker != Checker` & Kế thừa khi qua đời | Trưởng họ tự duyệt phiếu của mình khi có Trưởng họ khác trong tenant; hoặc người tạo qua đời (`is_alive = false`). | Bị chặn tự duyệt nếu có người duyệt Cửa 2 khác (nếu chỉ có 1 người thì bắt buộc nhập `review_note` + log `self_approved: true`); nhánh của người qua đời tự động fallback quyền về `TRUONG_CHI`. |
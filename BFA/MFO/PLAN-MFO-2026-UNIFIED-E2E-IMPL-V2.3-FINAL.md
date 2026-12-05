# KẾ HOẠCH TRIỂN KHAI HỢP NHẤT E2E: RP/OP ONBOARDING ↔ SINGLE 5L PIPELINE (V2.3 FINAL)

**Mã tài liệu:** `PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.3-FINAL`  
**Phiên bản:** 2.3 (Final — Sẵn sàng triển khai Code & Migration)  
**Ngày cập nhật:** 2026-12-05  

**Căn cứ kiến trúc & đặc tả đồng bộ:**
* `ARCH-SPEC-RBAC-REBAC-2026-V1.3` (CLOSED — Phân quyền 4 tầng, `created_by_member_id`, `MX`, `ANCHORED_SUBTREE`)
* `FTDI-PRACTICAL-SPEC-1.0.5` (ACTIVE — Lõi `parentages`, `Source/Citation`, `SelectionPolicy` & `Source Tier`)
* `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3` (FINAL — Kho `provisional_trees` kèm FK/Index/Anti-Circular Hint & Quản trị 2 Cửa thích ứng)

---

## 1. TỔNG QUAN KIẾN TRÚC & LUỒNG NGHIỆP VỤ E2E (V2.3)

Tài liệu này quy định thiết kế kỹ thuật chi tiết và lộ trình triển khai theo lát cắt dọc (Vertical Slices) cho toàn bộ chuỗi nghiệp vụ: **RP/OP Onboarding $ightarrow$ AuthorityScopeService $ightarrow$ Kho Cụm Dự Bị (`provisional_trees`) & Canvas 5L $ightarrow$ Quản trị 2 Cửa $ightarrow$ Ghi sổ `members`, `marriages`, `parentages` & `citations`**.

### Sơ đồ Luồng Nghiệp vụ Hợp nhất (BPMN 2.0 Swimlane)

```mermaid
flowchart TD
    classDef eu fill:#1e3a8a,stroke:#172554,stroke-width:2px,color:#ffffff
    classDef elder fill:#0d9488,stroke:#115e59,stroke-width:2px,color:#ffffff
    classDef admin fill:#d97706,stroke:#78350f,stroke-width:2px,color:#ffffff
    classDef sys fill:#334155,stroke:#0f172a,stroke-width:2px,color:#f8fafc,stroke-dasharray: 5 5
    classDef gate fill:#fef08a,stroke:#ca8a04,stroke-width:2px,color:#854d0e,font-weight:bold

    subgraph EU ["1. END USER / TRƯỞNG CHI / MX"]
        U1([Bắt đầu RP/OP hoặc Mở MFO]):::eu --> U2[Điền Form RAP / Mở OpMfoPlanPage]:::eu
        U2 --> U3[Vẽ Canvas 5L theo 1 trong 5 Seed Modes]:::eu
        U3 --> U4{Chế độ khai báo?}:::gate
        U4 -- ANCHORED / SUBTREE --> U5[Nộp Lô MFO Nhánh Có Điểm Neo]:::eu
        U4 -- UN_EP / MULTI_CLUSTER --> U6[Lưu & Nộp Cụm vào provisional_trees]:::eu
    end

    subgraph SYS_AUTH ["2. AUTHORITY SCOPE & DEDUPLICATION"]
        S1[AuthorityScopeService: Giải quyền 4 tầng]:::sys
        S2{Deduplication >= 75?}:::gate
        S3[Khóa duyệt RP/OP nếu thiếu confirmDistinctPerson]:::sys
        S4[(Duyệt RP/OP: Ghi approved_ep_member_id & Tạo Source MX)]:::sys
        U1 --> S1
        U2 --> S2
        S2 -- Có --> S3 --> S4
        S2 -- Không --> S4
    end

    subgraph GATE1 ["3. CỬA 1 (TRƯỞNG CHI / BIÊN SOẠN)"]
        G1_CHK{Người nộp là TRUONG_CHI của nhánh?}:::gate
        G1_REV[Cửa 1: Thẩm định + Hiển thị Provenance Badge]:::elder
        G1_DEC{Cụm UN_EP đã rõ EP?}:::gate
        G1_STORE[(Lưu Kho provisional_trees: VERIFIED_CLUSTER)]:::sys
        U5 --> G1_CHK
        G1_CHK -- Có (Bypass Gate 1) --> G2_IN
        G1_CHK -- Không --> G1_REV
        U6 --> G1_REV
        G1_REV --> G1_DEC
        G1_DEC -- Chưa rõ EP --> G1_STORE
        G1_DEC -- Đã chốt Solid Box --> G2_IN
    end

    subgraph GATE2 ["4. CỬA 2 (TRƯỞNG HỌ — ACID TRANSACTION)"]
        G2_IN[Hàng đợi Cửa 2: READY_FOR_GATE2]:::admin
        G2_GUARD{Check Maker != Checker & Cycle Fail-Closed}:::gate
        G2_DB[(Ghi members + marriages + parentages + Citation MX + merged_at)]:::sys
        G2_RECOMP([Chạy GENERATION_RECOMPUTE & Hoàn tất]):::sys
        G2_IN --> G2_GUARD --> G2_DB --> G2_RECOMP
    end
```

---

## 2. GAP ANALYSIS & DANH MỤC TÁC ĐỘNG SOURCE CODE

| Hạng mục | Hiện trạng | Hành động | Module / File liên quan |
| :--- | :--- | :--- | :--- |
| **Schema RBAC + FTDI + Provisional** | Thiếu FK trên `member_offices`, `profile_edit_grants` và thiếu bảng `provisional_trees` | **Migration** | `prisma/schema.prisma` (bổ sung đầy đủ FK, index & `merged_at` ở node) |
| **Bộ máy giải quyền 4 tầng** | Phân quyền rải rác theo `members.role` | **Tạo mới** | `src/modules/auth/authority-scope.service.js` |
| **Duyệt RP/OP & Nguồn `MX`** | Chưa ghi `approved_ep_member_id` và chưa sinh `Source` khi cấp grant | **Patch** | `src/modules/onboarding/onboarding.service.js`, `deduplication.service.js` |
| **API `seed-context` (5 Modes)** | Chưa hỗ trợ `ANCHORED_SUBTREE` (> 5L) và `MULTI_CLUSTER_UN_EP` | **Tạo mới** | `src/modules/mfo/mfo.seed.js`, `mfo.controller.js` |
| **Kho Cụm Dự Bị (`provisional_trees`)** | Chưa tách khỏi `members` / `proposals` | **Tạo mới** | `src/modules/mfo/provisional-tree.service.js`, `provisional-tree.routes.js` |
| **Cửa 1 & Cửa 2 (`executeGate2DbMutation`)** | Thiếu Bypass Gate 1 cho Trưởng chi, thiếu sinh `Citation` & `marriages` | **Patch** | `src/modules/mfo/mfo.service.js`, `mfoPlanProcess.definition.js` |
| **Frontend Canvas & Admin UI** | Thiếu thẻ Provenance Badge, tìm kiếm đa cụm và nút Lưu Kho Dự Bị | **Patch** | `OpMfoPlanPage.jsx`, `AdminMfoPlanPage.jsx`, `AdminUserApprovalPage.jsx` |

---

## 3. ĐẶC TẢ KỸ THUẬT BẮT BUỘC (TECHNICAL CONTRACTS)

### 3.1 Response của `GET /api/mfo/plans/seed-context` (5 Ngữ cảnh)

```json
{
  "ok": true,
  "mode": "NEW_EU_EP_LOCKED | NEW_EU_UN_EP | EEU_ANCHORED | ANCHORED_SUBTREE | MULTI_CLUSTER_UN_EP",
  "bypass_gate1": false,
  "drawing_direction": "TOP_DOWN_ONLY | ITERATIVE_5L_SUBTREE | CLUSTER_5L",
  "locked_anchor_member": {
    "id": "uuid | null",
    "full_name": "string | null",
    "generation": 4
  },
  "allowed_root_branch_ids": ["uuid"],
  "active_grant": {
    "id": "uuid | null",
    "scope": "SUBTREE_EXPAND | UNANCHORED_5L | null",
    "quota": 1,
    "used_count": 0,
    "default_source_id": "uuid | null"
  },
  "verified_clusters": [
    { "id": "uuid", "code": "CLU-2026-001", "title": "Nhánh cụ Đồ Chiểu", "node_count": 12 }
  ]
}
```

### 3.2 Quy tắc Validation & Khóa An Toàn trên `provisional-tree.service.js`
1. **Anti-Circular Hint (`BỔ-02`):**
   - Trước khi lưu `hint_provisional_node_id`, kiểm tra `targetNode.tree_id !== currentNode.tree_id` và `targetNode.tree.status === 'VERIFIED_CLUSTER'`.
   - Trước khi chuyển trạng thái sang `READY_FOR_GATE2`, chạy thuật toán duyệt đồ thị có hướng (BFS/DFS) trên tập các `provisional_trees` liên kết qua `hint_provisional_node_id` để đảm bảo không tồn tại chu trình (`CIRCULAR_CLUSTER_HINT`).
2. **Đa hôn 1-N (`LÀM-01`):**
   - Khi tạo `provisional_tree_nodes` với `spouse_of_node_id != null`, bắt buộc kiểm tra `spouseOfNode.tree_id === currentNode.tree_id` và tự động gán `spouse_order` tăng dần (`1, 2, 3...`).
3. **Kế thừa khi qua đời (`is_alive` Fallback):**
   - Nếu `tree.createdByMember.is_alive === false`, `AuthorityScopeService.resolveEffectiveOwner()` cho phép `TRUONG_CHI` hoặc `BIEN_SOAN` thực hiện thao tác `attach-anchor` để gắn `resolved_anchor_member_id` cho cụm dự bị đó.

### 3.3 Giao dịch Nguyên tử Cửa 2 (`executeGate2DbMutation`)
Trong một `prisma.$transaction` có `SELECT pg_advisory_xact_lock(hashtext('topology:' || tenantId))`:
1. Kiểm tra `Maker != Checker`: Nếu `submitterUserId === approverUserId`, truy vấn số lượng thành viên đang giữ chức danh Cửa 2 (`TRUONG_HO`, `TRUONG_TOC`) trong `tenant_id`. Nếu count > 1 $ightarrow$ chặn `HTTP 403 MAKER_CHECKER_VIOLATION`. Nếu count === 1 $ightarrow$ yêu cầu `review_note.length >= 10` và ghi `self_approved: true` vào `business_process_logs`.
2. Tạo các bản ghi `members` mới với `created_by_member_id = submitter.member_id`.
3. Tạo các bản ghi `marriages` cho các cặp vợ chồng (sắp xếp theo `spouse_order`).
4. Tạo `citations` (`source_id = grant.default_source_id || userDefaultSourceId`, `locator = 'MFO_TICKET::' + ticketId`) và ghi toàn bộ quan hệ cha-con vào `parentages` kèm `primary_citation_id` + `evidence_links`, áp dụng thứ bậc `Source Tier` của `SelectionPolicy` (`Tier 1 > Tier 2 > Tier 3 > Tier 4`).
5. Nếu nguồn từ `provisional_trees`: cập nhật `materialized_member_id` và `merged_at = now()` trên từng `provisional_tree_nodes` (giữ nguyên bản ghi để audit), đặt `provisional_trees.status = MERGED`, tăng `used_count` trên `profile_edit_grants`, và gọi `recomputeGenerations(tenantId, rootMemberId)`.

---

## 4. LỘ TRÌNH TRIỂN KHAI THEO LÁT CẮT DỌC (VERTICAL SLICES)

### Lát 0: Schema Migration & `AuthorityScopeService` (Nền tảng)
1. Cập nhật `prisma/schema.prisma` theo `ARCH-SPEC-RBAC-REBAC-2026-V1.3`, `FTDI-PRACTICAL-SPEC-1.0.5` và `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3` (bao gồm `member_offices`, `profile_edit_grants`, `provisional_trees`, `provisional_tree_nodes` với đầy đủ FK & Index).
2. Chạy migration additive và script backfill `members.role` $ightarrow$ `member_offices` (bật Dual-Write).
3. Xây dựng `AuthorityScopeService` (4 tầng giải quyền, `AllowedScope(EU)`, `resolveEffectiveOwner()`).

### Lát 1: RP/OP Approval, Deduplication & Nguồn `MX`
1. Cập nhật Form RAP (`SP-CORE` / `SP-EXTENDED`) và `deduplication.service.js` (chặn `HTTP 422` khi `score >= 75` thiếu `confirm_distinct_person`).
2. Cập nhật Transaction duyệt `DA_DUYET`: ghi `user_member_links.approved_ep_member_id`, cấp grant (`SUBTREE_EXPAND` / `UNANCHORED_5L`) và tự động tạo bản ghi `sources` (`DELEGATED_INFORMANT`) gắn vào `default_source_id`.

### Lát 2: Kho Cụm Dự Bị (`provisional_trees`) & Seed Context 5 Chế Độ
1. Triển khai `GET /api/mfo/plans/seed-context` hỗ trợ 5 chế độ (bao gồm cuốn chiếu `ANCHORED_SUBTREE` > 5L và `MULTI_CLUSTER_UN_EP`).
2. Xây dựng `provisional-tree.service.js` với CRUD cụm dự bị, hỗ trợ đa hôn `spouse_order`, tìm kiếm đối chiếu trên Cây Chính + `VERIFIED_CLUSTER`, và chặn vòng lặp `Anti-Circular Hint`.
3. Cập nhật `OpMfoPlanPage.jsx` theo 5 chế độ khởi tạo Canvas.

### Lát 3: Quản trị Hai Cửa Thích Ứng, Ghi sổ `Parentages/Citations` & E2E QA
1. Cập nhật Cửa 1 (`AdminMfoPlanPage.jsx`): hiển thị **Submitter Provenance Badge**, nút **"Xác nhận lưu Kho Cụm Dự Bị (`VERIFIED_CLUSTER`)"** cho `UN_EP`, và cơ chế **Bypass Gate 1** cho Trưởng chi.
2. Cập nhật Cửa 2 (`executeGate2DbMutation`): chốt `Solid Box`, ghi `members`, `marriages`, `parentages`, `citations` theo `Source Tier`, cập nhật `merged_at` trên `provisional_tree_nodes`, và chạy `GENERATION_RECOMPUTE`.
3. Chạy bộ kiểm thử nghiệm thu toàn diện (QA Matrix).

---

## 5. MA TRẬN TIÊU CHÍ NGHIỆM THU (QA ACCEPTANCE CRITERIA V2.3)

| Mã Kịch bản | Tên Kịch bản | Điều kiện đầu vào | Kết quả mong đợi (Expected Result) |
| :--- | :--- | :--- | :--- |
| **QA-E2E-01** | Khóa phạm vi tìm kiếm & sửa của EU (`AllowedScope`) | EU đăng nhập và tìm kiếm thành viên thuộc chi khác trên `/op/members`. | Chỉ trả về các thành viên trong `AllowedScope(EU)`; khóa nút sửa trên bản ghi gốc của `EP`. |
| **QA-E2E-02** | Khai báo Chi dài 9 đời cuốn chiếu (`ANCHORED_SUBTREE`) | `MX` được cấp `SUBTREE_EXPAND` gắn `EP_Chi2` (và tự động tạo `Source` `Tier 3`). | `MX` nộp 3 đợt 5L nối tiếp (`Đời 0..4 -> 4..8 -> 8..9`); Cửa 2 ghi sổ đầy đủ kèm `Citation` trỏ tới `Source` của `MX`. |
| **QA-E2E-03** | Dòng họ "lỗ chỗ" lưu Kho Dự Bị (`VERIFIED_CLUSTER`) | `MX` có `UNANCHORED_5L` (`quota = NULL`) dựng 2 cụm rời (có 2 vợ `spouse_order = 1, 2`). | Cửa 1 xác nhận lưu kho `VERIFIED_CLUSTER` (không đẩy lên Cửa 2); Cây Chính không bị thêm node rác. |
| **QA-E2E-04** | Chống Circular Hint & Hợp nhất cụm (`MERGED`) | Cụm A gợi ý nối Cụm B; thử gợi ý ngược Cụm B -> Cụm A; sau đó gắn `EP` cho Cụm A. | Hệ thống chặn `CIRCULAR_CLUSTER_HINT`; khi gắn `EP` và duyệt Cửa 2, toàn bộ node hợp nhất vào Cây Chính và lưu `merged_at`. |
| **QA-E2E-05** | Trưởng chi khai báo chi của mình (`Bypass Gate 1`) | User giữ chức danh `TRUONG_CHI` của Chi 1 nộp phiếu `ANCHORED_SUBTREE`. | Phiếu bỏ qua Cửa 1, đi thẳng vào hàng đợi Cửa 2 của Trưởng họ. |
| **QA-E2E-06** | Kế thừa quyền khi người tạo qua đời (`is_alive = false`) | Người lập nhánh/cụm dự bị có `is_alive = false`. | `resolveEffectiveOwner()` tự động cấp quyền quản trị và gắn `EP` cho Trưởng chi đương nhiệm. |

# ĐẶC TẢ KỸ THUẬT END-TO-END: UNIFIED 5L PIPELINE, ADAPTIVE TWO-GATE GOVERNANCE & PROVISIONAL CLUSTER ENGINE

* **Mã tài liệu:** `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.2`
* **Phiên bản:** `2.2.0-UNIFIED-SSOT-FINAL`
* **Ngày ban hành:** `2026-12-05`
* **Kế thừa & Thay thế:** `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1`
* **Tài liệu nền tảng đồng bộ (Bộ 3 SSOT):**
  1. `ARCH-SPEC-RBAC-REBAC-2026-V1.3` (Phân quyền 4 tầng, Sở hữu `created_by_member_id`, Ủy quyền `MX`)
  2. `FTDI-PRACTICAL-SPEC-1.0.5` (Family Tree Core Engine: `parentages`, `Source` / `Citation`, `SelectionPolicy`)
  3. `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.2` (Tài liệu này — Động cơ thực thi 5L, Cửa 1/Cửa 2 & Kho cụm dự bị `provisional_trees`)
* **Trạng thái:** **APPROVED — Sẵn sàng triển khai Prisma Schema Migration & Backend/Frontend**

---

## 1. Bảng Thuật ngữ và Từ viết tắt (Glossary & Acronyms)

| Thuật ngữ / Viết tắt | Tên đầy đủ / Nghĩa tiếng Việt | Định nghĩa Chuẩn hóa trong MFO Pipeline V2.2 |
| :--- | :--- | :--- |
| **SSOT** | Single Source of Truth | Nguồn chân lý duy nhất: `members` + `parentages` cho Cây Chính; `provisional_trees` cho Cụm dự bị chưa nối; `member_offices` + `profile_edit_grants` cho Quyền hạn. |
| **EU / New EU / EEU** | End User / New End User / Existing End User | `New EU` là thành viên mới đăng ký qua RP/OP; `EEU` là thành viên đã có sẵn trên Cây Chính. |
| **MX** | Member X *(Người được ủy quyền không chức danh)* | Thành viên (`New EU` hoặc `EEU`) không giữ chức danh Trưởng chi/Trưởng họ nhưng nắm giữ phả liệu và được Admin cấp quyền qua `profile_edit_grants`. |
| **EP (`EP1` / `EP2`)** | Entry Point *(Điểm neo vào Cây Chính)* | Thành viên trên Cây Chính làm gốc xuất phát. `EP1` do EU khai & Admin duyệt; `EP2` do Admin chỉ định. |
| **5L Sliding Window** | Cửa sổ nhập liệu 5 đời (`Đời 0 -> Đời 4`) | Đơn vị thao tác trên Canvas giúp người lớn tuổi dễ nhìn và Cửa 1/Cửa 2 dễ duyệt từng mẻ (`batch`). |
| **ANCHORED_SUBTREE** | Mở rộng nhánh có điểm neo (> 5L) | Chế độ cho phép Trưởng chi hoặc `MX` khai báo cuốn chiếu nhiều cụm 5L nối tiếp nhau từ một `EP` đã chỉ định, không giới hạn tổng số đời. |
| **UN_EP / Provisional Cluster** | Cụm phả hệ dự bị chưa nối điểm neo | Cụm cây chưa xác định được mắt xích nối lên Thủy tổ/Cây Chính; được Cửa 1 xác nhận lưu vào bảng `provisional_trees` (`VERIFIED_CLUSTER`) mà **chưa cần qua Cửa 2**. |
| **Dotted Box / Solid Box** | Điểm neo giả thuyết / Điểm neo chính thức | `Dotted Box` là gợi ý điểm nối ở Cửa 1 (`proposed_anchor_member_id`); `Solid Box` là điểm nối chốt chính thức (`resolved_anchor_member_id`) để kích hoạt Cửa 2. |
| **Cửa 1 / Cửa 2** | Gate 1 (Thẩm định Chi) / Gate 2 (Ghi sổ Cây Chính) | **Cửa 1** thẩm định tính xác thực tư liệu (và xác nhận lưu kho cụm dự bị nếu là `UN_EP`). **Cửa 2** chỉ kích hoạt khi đã có `EP` chính thức để ghi sổ vào `members` & `parentages`. |

---

## 2. Mục tiêu và Kiến trúc Tổng thể (Architecture Overview)

### 2.1. Ba nguyên lý cốt lõi của V2.2
1. **Cô lập tuyệt đối Cụm chưa nối (`provisional_trees`) khỏi Cây Chính (`members`):**
   * Bảng `members` và `parentages` **chỉ chứa các thành viên đã xác định vị trí huyết thống trên Cây Chính**.
   * Các cụm chưa biết điểm nối (`UN_EP`) được lưu trữ riêng trong bảng `provisional_trees` và `provisional_tree_nodes`. Cửa 1 xác nhận cụm hợp lệ (`VERIFIED_CLUSTER`) để lưu kho bền vững và đối chiếu chéo giữa các cụm; **chỉ khi xác định rõ `EP` (`READY_FOR_GATE2`) mới đưa lên Cửa 2** để hợp nhất vào Cây Chính.
2. **Hỗ trợ khai báo toàn Chi > 5 đời bằng cơ chế Cửa sổ Cuốn chiếu (`ANCHORED_SUBTREE`):**
   * Mỗi lần trình duyệt trên Canvas vẫn là một cụm tối đa 5 đời (`5L Sliding Window`), nhưng Trưởng chi hoặc `MX` có grant `SUBTREE_EXPAND` được phép nối tiếp nhiều đợt (`Đời 0..4` $\rightarrow$ `Đời 4..8` $\rightarrow$ `Đời 8..12`...) đi xuống từ tổ tiên gốc (`EP`) của chi.
3. **Kiểm soát phạm vi & Nguồn sử liệu khép kín (`RBAC V1.3` + `FTDI v1.0.5`):**
   * Mọi thao tác tìm kiếm, sửa đổi của EU thường đều bị khóa chặt trong `AllowedScope(EU)` (`members.created_by_member_id` + `approved_ep_member_id`).
   * Mọi quan hệ ghi sổ ở Cửa 2 đều tự động sinh `Citation` (`MFO_TICKET::<id>`) trỏ tới `Source` của người khai (`DELEGATED_INFORMANT` đối với `MX` hoặc `SELF_REPORTED` đối với EU thường).

### 2.2. Sơ đồ Luồng Vận hành Hợp nhất (Unified E2E Flow)

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│ 1. KHỞI TẠO NGỮ CẢNH (AuthorityScopeService -> GET /api/mfo/plans/seed-context)  │
│ Phân loại 5 chế độ:                                                              │
│ [A] NEW_EU_EP_LOCKED   [B] EEU_ANCHORED      [C] ANCHORED_SUBTREE (> 5L)         │
│ [D] NEW_EU_UN_EP (1 cụm)                     [E] MULTI_CLUSTER_UN_EP (MX nhiều cụm)│
└──────────────────────────┬───────────────────────────────────┬───────────────────┘
                           │ (Đã có EP: A, B, C)               │ (Chưa có EP: D, E)
                           ▼                                   ▼
┌──────────────────────────────────────────┐ ┌─────────────────────────────────────┐
│ 2A. LUỒNG CÓ ĐIỂM NEO (ANCHORED FLOW)    │ │ 2B. LUỒNG CỤM DỰ BỊ (UN_EP FLOW)    │
│ • Vẽ 5L từ EP (hoặc cuốn chiếu từ đời 4) │ │ • Vẽ 5L vào provisional_tree_nodes  │
│ • Lưu nháp vào proposals (MFO_REVIEW)    │ │ • Đối chiếu Main Tree & Verified    │
│ • Nộp Cửa 1 (Trưởng chi duyệt; nếu người │ │   Clusters để gắn hint đối chiếu    │
│   nộp là Trưởng chi -> đi thẳng Cửa 2)   │ │ • Nộp Cửa 1 -> Xác nhận tư liệu     │
│                                          │ │   => Lưu kho VERIFIED_CLUSTER       │
└──────────────────────────┬───────────────┘ │   (KHÔNG làm phiền Cửa 2!)          │
                           │                 └─────────────────┬───────────────────┘
                           │                                   │ (Khi tìm thấy mắt xích
                           │                                   │  & chốt Solid Box EP)
                           ▼                                   ▼
┌──────────────────────────────────────────────────────────────────────────────────┐
│ 3. CỬA 2 — PHÊ DUYỆT & GHI SỔ CÂY CHÍNH (executeGate2DbMutation)                 │
│ • Kiểm tra Maker != Checker & khóa cứng nếu UN_EP chưa có Solid Box EP           │
│ • Ghi members (gán created_by_member_id = submitter.member_id)                   │
│ • Ghi parentages + tự động sinh Citation (MFO_TICKET::<id>) từ Source của MX     │
│ • Nếu từ provisional_trees: cập nhật materialized_member_id & status = MERGED    │
└──────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Năm Ngữ cảnh Khởi tạo Canvas (`seed-context` Matrix)

Hàm `AuthorityScopeService.resolveMfoSeedContext(tenantId, userId)` trả về chính xác 1 trong 5 chế độ làm việc sau cho `OpMfoPlanPage.jsx`:

| Chế độ (`seedMode`) | Điều kiện kích hoạt (SSOT) | Quy tắc Đời 0 (Root Node) | Quy tắc Thao tác & Tìm kiếm trên Canvas | Luồng Duyệt |
| :--- | :--- | :--- | :--- | :--- |
| **1. `NEW_EU_EP_LOCKED`** | `New EU` có `user_member_links.approved_ep_member_id != NULL` và **không** có grant `SUBTREE_EXPAND`. | **Khóa cứng** vào `approved_ep_member_id`. | • Được tạo hôn phối (`marriages`) và con/cháu (`Đời 1..4`) từ `EP`, nhưng **cấm sửa/xóa bản ghi gốc của `EP`**.<br>• Cấm *"Chọn từ sổ họ"* toàn cây; cấm *"Khai khuyết danh"* ô trống. | Cửa 1 $\rightarrow$ Cửa 2 |
| **2. `EEU_ANCHORED`** | `EEU` đã có `member_id` trên Cây Chính, không có grant mở rộng đặc biệt. | Chọn được trong `AllowedScope(EEU)` (`eeu.member_id` hoặc nút do mình tạo). | • Chỉ sửa được các nút có `created_by_member_id == eeu.member_id`; các nút khác hiển thị ở chế độ **Chỉ xem (`readOnly`)**.<br>• Không bị khóa cứng vào 1 điểm neo duy nhất nếu đã tạo nhiều nhánh con. | Cửa 1 $\rightarrow$ Cửa 2 |
| **3. `ANCHORED_SUBTREE`** *(Khai chi > 5L)* | Thành viên giữ `member_offices` (`TRUONG_CHI` / `TRUONG_NGANH` / `TRUONG_BRANCH`) **HOẶC** `MX` có grant `SUBTREE_EXPAND` (`status = HIEU_LUC`). | **Mở khóa Đời 0** cho phép chọn bất kỳ hậu duệ nào trong nhánh `EP` gốc / `branch_id` được giao. | • **Khai báo cuốn chiếu > 5 đời:** Đợt 1 vẽ `Đời 0..4` từ `EP_Goc_Chi`; sau khi Cửa 2 duyệt, Đợt 2 chọn hậu duệ ở Đời 4 làm Đời 0 mới để vẽ `Đời 5..8`, lặp lại đến hết chi (tuân thủ `branches.max_generation_span` nếu có). | • Nếu là `TRUONG_CHI` của nhánh đó: **Thẳng Cửa 2**.<br>• Nếu là `MX`: Cửa 1 $\rightarrow$ Cửa 2. |
| **4. `NEW_EU_UN_EP`** | `New EU` được duyệt RP/OP dạng `UN_EP` (hoặc có grant `UNANCHORED_5L` với `quota = 1`). | Tự nhập người cao nhất trong cụm 5L làm Đời 0 tạm (`relative_generation = 0`). | • Lưu vào bảng `provisional_trees` (`quota = 1`).<br>• Được dùng *"Chọn từ sổ họ"* (chỉ tìm trên **Cây Chính**) để gắn thẻ đối chiếu `hint_main_member_id` mà **không ghi đè nhánh trên**. | Cửa 1 $\rightarrow$ Kho `VERIFIED_CLUSTER` (Chờ chốt `EP` mới vào Cửa 2) |
| **5. `MULTI_CLUSTER_UN_EP`** *(Dòng họ "lỗ chỗ")* | `MX` hoặc `BIEN_SOAN` có grant `UNANCHORED_5L` với `quota > 1` hoặc `quota = NULL`. | Tự nhập gốc cục bộ cho từng cụm 5L rời rạc. | • Được tạo nhiều `provisional_trees` (`Cụm A`, `Cụm B`, `Cụm C`...).<br>• Được tìm kiếm đối chiếu trên cả **Cây Chính (`members`)** lẫn **Kho Cụm Dự Bị (`provisional_tree_nodes` trạng thái `VERIFIED_CLUSTER`)** để gắn thẻ nối cụm (`hint_provisional_node_id`). | Cửa 1 $\rightarrow$ Kho `VERIFIED_CLUSTER` (Chờ chốt `EP` mới vào Cửa 2) |

---

## 4. Đặc tả Schema Kho Cụm Dự Bị (`provisional_trees` & `provisional_tree_nodes`)

Bổ sung vào `prisma/schema.prisma` để tách biệt hoàn toàn các cụm chưa nối khỏi Cây Chính (`members` / `parentages`):

```prisma
// ============================================================================
// KHO LƯU TRỮ CÁC CỤM PHẢ HỆ DỰ BỊ CHƯA NỐI ĐIỂM NEO (UN_EP / CLUSTER TREES)
// ============================================================================
model provisional_trees {
  id                        String                  @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id                 String                  @db.VarChar(36)
  code                      String                  @db.VarChar(30) // VD: "CLU-2026-001"
  title                     String                  @db.VarChar(255) // VD: "Cụm nhánh Đời 6-8 họ Phạm"
  description               String?                 @db.Text

  // Nguồn gốc & Quyền sở hữu (SSOT từ RBAC V1.3 & FTDI v1.0.5)
  created_by_user_id        String                  @db.VarChar(36)
  created_by_member_id      String?                 @db.VarChar(36)
  grant_id                  String?                 @db.VarChar(36) // Nối tới profile_edit_grants (UNANCHORED_5L)
  source_id                 String?                 @db.VarChar(36) // Nối tới sources (DELEGATED_INFORMANT của MX)

  // Vòng đời cụm dự bị: Chỉ qua Cửa 2 khi status = READY_FOR_GATE2 (đã chốt EP)
  status                    provisional_tree_status @default(DRAFT)

  // Điểm neo giả thuyết (Cửa 1 đề xuất) & Điểm neo chốt (Kích hoạt Cửa 2)
  proposed_anchor_member_id String?                 @db.VarChar(36) // Dotted Box do Cửa 1 gợi ý
  proposed_anchor_relation  String?                 @db.VarChar(30) // VD: "CON_CUA", "CHAU_NOI_CUA"
  resolved_anchor_member_id String?                 @db.VarChar(36) // Solid Box khi xác định được EP chính thức
  merged_into_branch_id     String?                 @db.VarChar(36) // Branch đích sau khi Cửa 2 hợp nhất
  merged_at                 DateTime?               @db.Timestamptz(6)
  merged_by                 String?                 @db.VarChar(36)

  reviewed_by               String?                 @db.VarChar(36) // Người duyệt Cửa 1 xác nhận cụm hợp lệ
  reviewed_at               DateTime?               @db.Timestamptz(6)
  review_note               String?                 @db.Text

  created_at                DateTime                @default(now()) @db.Timestamptz(6)
  updated_at                DateTime                @default(now()) @updatedAt @db.Timestamptz(6)
  deleted_at                DateTime?               @db.Timestamptz(6)

  tenant                    tenants                 @relation(fields: [tenant_id], references: [id], onDelete: Restrict)
  nodes                     provisional_tree_nodes[]

  @@unique([tenant_id, code])
  @@index([tenant_id, status])
  @@index([tenant_id, created_by_member_id])
  @@map("provisional_trees")
}

model provisional_tree_nodes {
  id                       String              @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id                String              @db.VarChar(36)
  tree_id                  String              @db.VarChar(36)

  // Thông tin nhân thân trong cụm dự bị (dùng để tìm kiếm đối chiếu điểm nối)
  full_name                String              @db.VarChar(255)
  alias                    String?             @db.VarChar(255)
  gender                   members_gender
  relative_generation      Int                 // Đời tương đối trong cụm (0 = gốc cụm, 1..4)
  birth_year               Int?
  death_year               Int?
  is_alive                 Boolean             @default(true)
  note                     String?             @db.VarChar(500)

  // Quan hệ nội cụm (tự tham chiếu trong cùng provisional_tree_nodes)
  parent_node_id           String?             @db.VarChar(36)
  spouse_of_node_id        String?             @db.VarChar(36)
  child_type               members_child_type? @default(CON_DE)

  // Thẻ gợi ý đối chiếu sang Cây Chính hoặc Cụm Dự Bị khác (Không ghi đè nhánh trên)
  hint_main_member_id      String?             @db.VarChar(36)
  hint_provisional_node_id String?             @db.VarChar(36)

  // Ánh xạ sang members.id thật sau khi Cửa 2 duyệt ghi sổ
  materialized_member_id   String?             @db.VarChar(36)

  tree                     provisional_trees   @relation(fields: [tree_id], references: [id], onDelete: Cascade)

  @@index([tenant_id, tree_id])
  @@index([tenant_id, full_name])
  @@map("provisional_tree_nodes")
}

enum provisional_tree_status {
  DRAFT             // Người khai đang dựng trên Canvas
  SUBMITTED_GATE1   // Đã nộp Cửa 1 thẩm định tính xác thực của tư liệu cụm
  VERIFIED_CLUSTER  // Cửa 1 đã xác nhận cụm hợp lệ, lưu kho chờ tìm điểm nối EP (Chưa vào Cửa 2)
  READY_FOR_GATE2   // Đã xác định rõ EP (resolved_anchor_member_id != NULL), đẩy sang Cửa 2 để ghi sổ
  MERGED            // Cửa 2 đã duyệt và hợp nhất toàn bộ nodes vào members + parentages
  REJECTED          // Cửa 1 hoặc Cửa 2 từ chối
}
```

---

## 5. Thiết kế Cửa 1 (`AdminMfoPlanPage`) & Cửa 2 (`Gate 2 Commit`)

### 5.1. Cửa 1 — Thẩm định Nội bộ & Quản lý Kho Cụm Dự Bị
* **Phân quyền hiển thị theo phạm vi chi (`Branch Tree Filtering`):**
  * `TRUONG_CHI` / `TRUONG_NGANH` chỉ nhìn thấy các phiếu `proposals` và `provisional_trees` thuộc `branch_id` mình quản lý (và các chi con đệ quy theo `branches.parent_id`) hoặc các phiếu `UN_EP` chưa gắn chi.
  * `TRUONG_HO` / `BIEN_SOAN` nhìn thấy toàn bộ phiếu trong `tenant_id`.
* **Thẻ định danh nguồn gốc (`Submitter Provenance Badge`):**
  * Mỗi phiếu bắt buộc hiển thị rõ: `[Họ tên người lập] • [Chi/Đời] • [Chức danh hoặc Nguồn khởi tạo: NEW_EU_EP_LOCKED / EEU_ANCHORED / ANCHORED_SUBTREE / UN_EP]`.
* **Hai hành động tách biệt tại Cửa 1:**
  1. **Đối với phiếu có điểm neo (`ANCHORED`):** Trưởng chi kiểm tra trùng lặp, gắn `Dotted Box` xác nhận vị trí và bấm **"Chuyển lên Cửa 2 (`APPROVED_GATE1`)"**.
  2. **Đối với cụm chưa rõ điểm neo (`UN_EP` — `provisional_trees`):** Trưởng chi / Ban biên soạn kiểm tra tính hợp lệ của tư liệu, có thể gắn gợi ý `proposed_anchor_member_id` (Dotted Box) nếu biết, rồi bấm **"Xác nhận lưu Kho Cụm Dự Bị (`VERIFIED_CLUSTER`)"**. Cụm được lưu an toàn mà **không đẩy sang Cửa 2**.
* **Cơ chế kích hoạt Cửa 2 cho Cụm Dự Bị (`Promote to Gate 2`):**
  * Khi Trưởng chi, Ban biên soạn hoặc Trưởng họ xác định được mắt xích nối cụm `VERIFIED_CLUSTER` vào một thành viên cụ thể trên Cây Chính (`resolved_anchor_member_id` = Solid Box), hệ thống chuyển trạng thái cụm sang `READY_FOR_GATE2` và đưa vào hàng đợi Cửa 2.

### 5.2. Cửa 2 — Chốt Điểm Neo & Ghi Sổ Cây Chính (`executeGate2DbMutation`)
Trước khi chạy giao dịch ghi vào CSDL, Backend bắt buộc kiểm tra **4 chốt chặn an toàn**:
1. **Chốt chặn Điểm neo (`Solid Box Guard`):** Từ chối ghi sổ (`400 ANCHOR_REQUIRED`) nếu là luồng `UN_EP` / `provisional_trees` mà `resolved_anchor_member_id` còn `NULL`.
2. **Chốt chặn Tách biệt Phê duyệt (`Maker != Checker`):** Nếu trong `tenant_id` có thành viên khác giữ quyền duyệt Cửa 2 (`TRUONG_HO` / `TRUONG_TOC` / `CLAN_ADMIN`), người lập phiếu không được tự duyệt. Nếu chỉ có duy nhất 1 người giữ quyền Cửa 2, cho phép tự duyệt nhưng bắt buộc nhập `review_note` và ghi cờ `self_approved: true` vào `business_process_logs`.
3. **Chốt chặn Sở hữu Dữ liệu (`Ownership Enforcement`):**
   * Mọi bản ghi `members` mới sinh ra bắt buộc gán `created_by_member_id = submitter.member_id`.
   * Với thao tác `UPDATE` lên thành viên có sẵn, chỉ cho phép nếu thành viên đó nằm trong `AllowedScope(submitter)` (hoặc người duyệt Cửa 2 có quyền biên tập toàn họ).
4. **Tự động hóa Nguồn sử liệu (`FTDI v1.0.5 Citation & EvidenceLink`):**
   * Xác định `sourceId`: lấy `grant.default_source_id` (`DELEGATED_INFORMANT` nếu nộp dưới quyền `MX`) hoặc `Source` mặc định của người nộp (`SELF_REPORTED`).
   * Tạo bản ghi `citations` với `locator = 'MFO_TICKET::' + ticketOrTree.id`.
   * Tạo các bản ghi `parentages` (`review_status = ACCEPTED`, `is_selected_for_lineage = true`, `primary_citation_id = citation.id`) và `evidence_links` (`relation_role = 'supports'`).
   * Nếu nguồn dữ liệu là `provisional_trees`: cập nhật `materialized_member_id` cho từng node, chuyển `provisional_trees.status = MERGED` và chạy `GENERATION_RECOMPUTE` từ `resolved_anchor_member_id` đi xuống.

---

## 6. Kế hoạch Triển khai Từng Bước (Implementation Roadmap)

Với bộ 3 đặc tả (`ARCH-SPEC-RBAC-REBAC-2026-V1.3` + `FTDI-PRACTICAL-SPEC-1.0.5` + `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.2`) đã hoàn tất, lộ trình triển khai code gồm 4 pha gọn nhẹ:

1. **Pha 1 — Cập nhật `prisma/schema.prisma` & Migration:**
   * Bổ sung FK relations và enums mở rộng cho `member_offices`, `profile_edit_grants` (kèm `default_source_id`, `quota`, `used_count`), `user_member_links.approved_ep_member_id`, index `[tenant_id, created_by_member_id, deleted_at]` trên `members`, và 2 bảng mới `provisional_trees` + `provisional_tree_nodes`.
2. **Pha 2 — Xây dựng `AuthorityScopeService` (Backend SSOT):**
   * Giải quyền 4 tầng, tính `AllowedScope(EU)`, xử lý kế thừa `resolveEffectiveOwner()` khi `is_alive = false`, tự động tạo `Source` khi cấp grant cho `MX`, và áp dụng lọc tìm kiếm trên `GET /api/members`.
3. **Pha 3 — Cập nhật `mfo.service.js` & API Cụm Dự Bị:**
   * Cập nhật `GET /api/mfo/plans/seed-context` hỗ trợ đủ 5 chế độ (bao gồm cuốn chiếu > 5L `ANCHORED_SUBTREE`).
   * Thêm API lưu/duyệt Cửa 1/ghép cụm cho `provisional_trees` (`VERIFIED_CLUSTER` $\rightarrow$ `READY_FOR_GATE2`).
   * Cập nhật `executeGate2DbMutation` ghi sổ `members` (`created_by_member_id`), `parentages`, `citations` và hợp nhất `provisional_trees`.
4. **Pha 4 — Cập nhật Giao diện Frontend (`OpMfoPlanPage.jsx`, `OpMemberSearchPage.jsx`, `AdminMfoPlanPage.jsx`):**
   * Hiển thị trạng thái `ANCHORED_SUBTREE` cuốn chiếu > 5L, nút lưu vào Kho Cụm Dự Bị cho `UN_EP`, thẻ `Submitter Provenance Badge` và luồng chốt `Solid Box` trên Cửa 1 / Cửa 2.
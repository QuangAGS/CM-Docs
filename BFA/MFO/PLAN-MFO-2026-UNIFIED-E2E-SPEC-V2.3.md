# PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3
## Đặc tả Kiến trúc & Luồng Thực thi Kỹ thuật End-to-End (SSOT)
### Unified 5L Pipeline, Kho Cụm Dự Bị (Provisional Trees) và Quản Trị Hai Cửa Thích Ứng

**Mã tài liệu:** `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3`  
**Phiên bản:** 2.3.0-UNIFIED-E2E-FINAL — Phê duyệt triển khai (Đã tích hợp Review `REVIEW-PLAN-MFO-V2.2-PROVISIONAL.md`)  
**Ngày ban hành:** 2026-12-05  
**Tài liệu nền tảng đồng bộ:**  
- `ARCH-SPEC-RBAC-REBAC-2026-V1.3` (CLOSED — SSOT Phân quyền 4 tầng, Sở hữu dữ liệu & Ủy quyền)  
- `FTDI-PRACTICAL-SPEC-1.0.5` (ACTIVE — Lõi `parentages`, `Source/Citation`, `SelectionPolicy` & `Source Tier`)  

> **Lịch sử cập nhật v2.3.0:** Tích hợp trọn vẹn 5 điểm phản biện từ `REVIEW-PLAN-MFO-V2.2-PROVISIONAL.md`:  
> 1. **`BỔ-01` (FK Relations):** Bổ sung đầy đủ `@relation` trên `provisional_trees` và `provisional_tree_nodes` (kèm tự tham chiếu `parentNode` / `spouseOfNode` và `hintMainMember` / `hintProvisionalNode`).  
> 2. **`BỔ-02` (Chống Circular Hint):** Bổ sung quy tắc khóa chéo ở tầng Service (`hint_provisional_node_id` bắt buộc khác `tree_id`, kiểm tra đồ thị gợi ý không tạo vòng lặp trước khi promote `READY_FOR_GATE2`).  
> 3. **`BỔ-03` (Index tối ưu):** Bổ sung index `[tenant_id, status, created_at]` trên `provisional_trees` và `[tenant_id, full_name, tree_id]` trên `provisional_tree_nodes`.  
> 4. **`LÀM-01` (Đa hôn trong cụm dự bị):** Chuẩn hóa `spouse_of_node_id` hỗ trợ **1-N** (một nút chồng/vợ có thể có nhiều nút vợ/chồng trỏ tới qua `spouse_of_node_id`, kèm `spouse_order` để giữ thứ tự bà cả/bà hai mà không cần tạo thêm bảng thứ 3).  
> 5. **`LÀM-02` (Lưu trữ bất biến sau `MERGED` & Đồng bộ `Source Tier` / `is_alive`):** Giữ nguyên bản ghi `provisional_tree_nodes` sau khi hợp nhất làm vết kiểm toán lịch sử (bổ sung cột `merged_at` ở cấp node), áp dụng `resolveEffectiveOwner()` khi người lập cụm qua đời (`is_alive = false`), và truyền `Source Tier` xuống Cửa 2.

---

## 1. Bảng Thuật ngữ và Từ viết tắt (Glossary & Acronyms)

| Thuật ngữ / Viết tắt | Tên đầy đủ / Nghĩa tiếng Việt | Định nghĩa chuẩn hóa trong MFO 5L Pipeline |
| :--- | :--- | :--- |
| **MFO 5L Pipeline** | Multi-Family / 5-Line Onboarding Pipeline | Quy trình nhập liệu, thẩm định và hợp nhất phả hệ theo từng cụm 5 đời (`Đời 0 -> Đời 4`) thông qua cơ chế kiểm soát 2 cửa. |
| **EU / New EU / EEU** | End User / New EU / Existing EU | Người dùng cuối. `New EU` là thành viên vừa duyệt gia nhập qua RP/OP; `EEU` là thành viên đã có sẵn hồ sơ chính thức trên Cây Chính. |
| **MX** | Member X (Người được ủy quyền không chức danh) | Thành viên (`New EU` hoặc `EEU`) không giữ chức danh Trưởng chi/Trưởng họ nhưng nắm giữ phả liệu của chi/cụm và được Admin cấp grant. |
| **EP (EP1 / EP2)** | Entry Point (Điểm neo vào Cây Chính) | Thành viên trên Cây Chính làm điểm xuất phát. `EP1` do EU khai và Admin duyệt; `EP2` do Admin chủ động chỉ định. |
| **EP_LOCKED** | Locked Entry Point (Khóa cứng Đời 0) | Chế độ khóa cứng nút Đời 0 vào `EP1` hoặc `EP2`; EU chỉ được phát triển nhánh đi xuống (`Đời 1..4`). |
| **UN_EP** | Unanchored Entry Point (Cụm chưa rõ điểm nối) | Cụm phả hệ chưa xác định được mắt xích nối lên Thủy tổ/Cây Chính; được lưu cô lập vào kho `provisional_trees` sau khi Cửa 1 xác nhận. |
| **provisional_trees** | Kho Cụm Phả hệ Dự bị | Hai bảng (`provisional_trees` & `provisional_tree_nodes`) lưu trữ các cụm `UN_EP` chưa nối điểm neo, tách biệt hoàn toàn khỏi Cây Chính (`members`). |
| **ANCHORED_SUBTREE** | Mở rộng nhánh có điểm neo (> 5L) | Chế độ cho phép Trưởng chi hoặc `MX` khai báo cuốn chiếu nhiều cụm 5L nối tiếp nhau từ một `EP` gốc đã chỉ định, không giới hạn 5 đời. |
| **Dotted Box / Solid Box** | Điểm neo giả thuyết / Điểm neo chính thức | `Dotted Box` là điểm nối do Cửa 1 đề xuất trên cụm dự bị; `Solid Box` là điểm nối đã được Cửa 2 phê duyệt chính thức để hợp nhất vào Cây Chính. |
| **Gate 1 / Gate 2** | Cửa 1 (Thẩm định Chi) / Cửa 2 (Ghi sổ Cây Chính) | Cửa 1 do Trưởng chi/Ban biên soạn thẩm định nội dung & lưu kho `VERIFIED_CLUSTER`; Cửa 2 do Trưởng họ chốt `Solid Box` và ghi sổ vào `members` + `parentages`. |

---

## 2. Bối cảnh Nghiệp vụ và Mục tiêu Nâng cấp

1. **Tách biệt hoàn toàn Kho Cụm Dự bị (`provisional_trees`) khỏi Cây Chính (`members`):**
   - Toàn bộ các cụm `UN_EP` chưa rõ điểm nối được lưu vào 2 bảng riêng `provisional_trees` và `provisional_tree_nodes`.
   - Cửa 1 có toàn quyền thẩm định tư liệu và xác nhận lưu kho (`VERIFIED_CLUSTER`) mà **không làm phiền Cửa 2**. Chỉ khi xác định rõ mắt xích nối lên Cây Chính (`resolved_anchor_member_id != NULL`), cụm mới chuyển sang `READY_FOR_GATE2` để Cửa 2 duyệt hợp nhất.
2. **Hỗ trợ khai báo Chi lớn (> 5 đời) theo cơ chế Cửa sổ Cuốn chiếu (`ANCHORED_SUBTREE`):**
   - Trưởng chi hoặc người được ủy quyền không chức danh (`MX` có grant `SUBTREE_EXPAND`) có thể xây dựng trọn vẹn một chi dài 8–15 đời từ tổ tiên gốc (`EP`) đã chỉ định bằng cách khai cuốn chiếu từng mẻ 5L (`Đời 0..4 -> Đời 4..8 -> Đời 8..12...`).
3. **Khóa chặt phạm vi tìm kiếm & sửa đổi của EU theo `AllowedScope(EU)`:**
   - Sử dụng `AuthorityScopeService` (`ARCH-SPEC-RBAC-REBAC-2026-V1.3`) để giới hạn kết quả tìm kiếm và quyền chỉnh sửa dựa trên `members.created_by_member_id`, `approved_ep_member_id` và `profile_edit_grants`, kèm quy tắc kế thừa `resolveEffectiveOwner()` khi người lập cụm qua đời (`is_alive = false`).
4. **Tự động hóa truy nguyên nguồn sử liệu (`MX -> Source / Citation`) & `Source Tier` tại Cửa 2:**
   - Mọi quan hệ cha-con được Cửa 2 ghi sổ vào `parentages` đều tự động sinh `Citation` (`MFO_TICKET::<id>`) trỏ tới `Source` của người khai / người được ủy quyền `MX` (`Tier 3: DELEGATED_INFORMANT`) để `SelectionPolicy` phân xử khi có xung đột.

---

## 3. Kiến trúc 5 Ngữ cảnh Khởi tạo Canvas (Seed Context Matrix)

Khi người dùng mở trang lập kế hoạch MFO (`/op/mfo/plans/new`), API `GET /api/mfo/plans/seed-context` gọi `AuthorityScopeService(tenantId, userId)` để xác định chính xác 1 trong 5 chế độ vận hành sau:

| Chế độ (`Context Mode`) | Đối tượng áp dụng | Hành vi Đời 0 & Phạm vi Canvas | Luồng Phê duyệt (`Gate Routing`) |
| :--- | :--- | :--- | :--- |
| **1. `NEW_EU_EP_LOCKED`** | New EU đã duyệt RP/OP với `EP1` hoặc `EP2` (không có grant `SUBTREE_EXPAND`). | Khóa cứng Đời 0 vào `approved_ep_member_id`. Chỉ được tạo hôn phối/con từ `EP` đi xuống (`Đời 1..4`). Cấm sửa thông tin gốc của `EP`. | Cửa 1 (Trưởng chi) $ightarrow$ Cửa 2 (Trưởng họ ghi sổ Cây Chính). |
| **2. `NEW_EU_UN_EP`** | New EU duyệt RP/OP ở chế độ `UN_EP` (mặc định `quota = 1`). | Tự do dựng duy nhất 1 cụm liên thông tối đa 5 đời. Được tìm tham chiếu Sổ Họ Chính để gắn gợi ý điểm nối (`hint_main_member_id`). | Cửa 1 duyệt lưu vào `provisional_trees` (`VERIFIED_CLUSTER`). Khi tìm được `EP` mới đẩy lên Cửa 2. |
| **3. `EEU_ANCHORED`** | EEU đã có trên Cây Chính (mở rộng nhánh gia đình trực tiếp). | Khởi tạo từ hồ sơ của chính EEU hoặc bất kỳ thành viên nào có `created_by_member_id = eeu.member_id`. | Cửa 1 (Trưởng chi) $ightarrow$ Cửa 2 (Trưởng họ ghi sổ Cây Chính). |
| **4. `ANCHORED_SUBTREE`** | Trưởng chi (`member_offices`) hoặc `MX` có grant `SUBTREE_EXPAND` gắn `EP` gốc. | Mở khóa Đời 0 trong phạm vi hậu duệ của `EP` gốc. Cho phép khai cuốn chiếu nhiều đợt 5L (> 5 đời) đi xuống đến hết chi. | • Trưởng chi: Đi thẳng Cửa 2 (`Bypass Gate 1`).<br>• `MX`: Qua Cửa 1 $ightarrow$ Cửa 2. |
| **5. `MULTI_CLUSTER_UN_EP`** | `MX` / Ban biên soạn có grant `UNANCHORED_5L` (`quota = N` hoặc `NULL`) dựng dòng họ đứt đoạn. | Được dựng nhiều cụm 5L rời rạc. Tìm đối chiếu được trên cả Cây Chính lẫn Kho Cụm Dự Bị (`provisional_tree_nodes`). | Từng cụm qua Cửa 1 lưu vào `provisional_trees` (`VERIFIED_CLUSTER`); ghép nối và qua Cửa 2 khi chốt được `EP`. |

---

## 4. Thiết kế Cơ sở Dữ liệu Chuẩn Hóa: Kho Cụm Dự Bị (`provisional_trees`)

### 4.1 Nguyên tắc Thiết kế & Giải quyết Các Điểm Phản Biện
- **Đầy đủ FK Relations (`BỔ-01`):** Khai báo toàn bộ `@relation` tới `users`, `members`, `profile_edit_grants`, `sources`, `branches` và quan hệ tự tham chiếu trên `provisional_tree_nodes` để Prisma hỗ trợ `include` / `join` trực tiếp.
- **Hỗ trợ Đa hôn 1-N gọn nhẹ (`LÀM-01`):** Trong `provisional_tree_nodes`, nhiều nút vợ/chồng có thể cùng trỏ `spouse_of_node_id` về một nút chồng/vợ duy nhất kèm cột `spouse_order` (`1 = Bà cả`, `2 = Bà hai`...). Khi Cửa 2 ghi sổ sang Cây Chính, hệ thống tự động sinh các bản ghi `marriages` tương ứng.
- **Lưu trữ bất biến sau `MERGED` (`LÀM-02`):** Sau khi Cửa 2 hợp nhất thành công, toàn bộ bản ghi `provisional_tree_nodes` **được giữ nguyên** làm dấu vết kiểm toán (không xóa), cập nhật `materialized_member_id` và `merged_at` trên từng node.

### 4.2 Prisma Schema Đầy Đủ (V2.3 Final)

```prisma
// ============================================================================
// KHO LƯU TRỮ CÁC CỤM PHẢ HỆ DỰ BỊ CHƯA NỐI ĐIỂM NEO (UN_EP / CLUSTER TREES)
// ============================================================================
model provisional_trees {
  id                        String                   @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id                 String                   @db.VarChar(36)
  code                      String                   @db.VarChar(30) // VD: "CLU-2026-001"
  title                     String                   @db.VarChar(255) // VD: "Nhánh cụ Đồ Chiểu - Chưa rõ nối đời 4"
  description               String?                  @db.Text

  // Nguồn gốc & Quyền sở hữu
  created_by_user_id        String                   @db.VarChar(36)
  created_by_member_id      String?                  @db.VarChar(36)
  grant_id                  String?                  @db.VarChar(36) // Nối tới profile_edit_grants (UNANCHORED_5L)
  source_id                 String?                  @db.VarChar(36) // Nối tới sources (DELEGATED_INFORMANT của MX)

  // Trạng thái vòng đời cụm dự bị (Không cần qua Cửa 2 cho tới khi có EP)
  status                    provisional_tree_status  @default(DRAFT)

  // Điểm neo giả thuyết (Cửa 1 đề xuất) & Điểm neo chốt (Khi chuyển sang Cửa 2)
  proposed_anchor_member_id String?                  @db.VarChar(36) // Dotted Box do Cửa 1 gợi ý
  proposed_anchor_relation  String?                  @db.VarChar(30) // VD: "CON_CUA", "CHAU_NOI_CUA"
  resolved_anchor_member_id String?                  @db.VarChar(36) // Solid Box khi xác định được EP để đưa vào Cửa 2
  merged_into_branch_id     String?                  @db.VarChar(36) // Branch đích sau khi Cửa 2 ghi sổ thành công
  merged_at                 DateTime?                @db.Timestamptz(6)
  merged_by                 String?                  @db.VarChar(36)

  reviewed_by               String?                  @db.VarChar(36) // Người duyệt Cửa 1 xác nhận cụm hợp lệ
  reviewed_at               DateTime?                @db.Timestamptz(6)
  review_note               String?                  @db.Text

  created_at                DateTime                 @default(now()) @db.Timestamptz(6)
  updated_at                DateTime                 @default(now()) @updatedAt @db.Timestamptz(6)
  deleted_at                DateTime?                @db.Timestamptz(6)

  // Relations đầy đủ (BỔ-01)
  tenant                    tenants                  @relation(fields: [tenant_id], references: [id], onDelete: Restrict, map: "fk_pt_tenant")
  createdByUser             users                    @relation("ProvisionalTreeCreatorUser", fields: [created_by_user_id], references: [id], onDelete: Restrict, map: "fk_pt_creator_user")
  createdByMember           members?                 @relation("ProvisionalTreeCreatorMember", fields: [created_by_member_id], references: [id], onDelete: SetNull, map: "fk_pt_creator_member")
  grant                     profile_edit_grants?     @relation("ProvisionalTreeGrant", fields: [grant_id], references: [id], onDelete: SetNull, map: "fk_pt_grant")
  source                    sources?                 @relation("ProvisionalTreeSource", fields: [source_id], references: [id], onDelete: SetNull, map: "fk_pt_source")
  proposedAnchor            members?                 @relation("ProvisionalProposedAnchor", fields: [proposed_anchor_member_id], references: [id], onDelete: SetNull, map: "fk_pt_proposed_anchor")
  resolvedAnchor            members?                 @relation("ProvisionalResolvedAnchor", fields: [resolved_anchor_member_id], references: [id], onDelete: SetNull, map: "fk_pt_resolved_anchor")
  mergedIntoBranch          branches?                @relation("ProvisionalMergedBranch", fields: [merged_into_branch_id], references: [id], onDelete: SetNull, map: "fk_pt_merged_branch")
  reviewer                  users?                   @relation("ProvisionalReviewer", fields: [reviewed_by], references: [id], onDelete: SetNull, map: "fk_pt_reviewer")
  merger                    users?                   @relation("ProvisionalMerger", fields: [merged_by], references: [id], onDelete: SetNull, map: "fk_pt_merger")
  nodes                     provisional_tree_nodes[]

  @@unique([tenant_id, code])
  @@index([tenant_id, status, created_at], map: "idx_pt_tenant_status_created") // BỔ-03
  @@index([tenant_id, created_by_member_id], map: "idx_pt_tenant_creator_member")
  @@map("provisional_trees")
}

model provisional_tree_nodes {
  id                       String                   @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id                String                   @db.VarChar(36)
  tree_id                  String                   @db.VarChar(36)

  // Thông tin nhân thân trong cụm dự bị
  full_name                String                   @db.VarChar(255)
  alias                    String?                  @db.VarChar(255)
  gender                   members_gender
  relative_generation      Int                      // Đời tương đối trong cụm (0 = gốc cụm, 1..4)
  birth_year               Int?
  death_year               Int?
  is_alive                 Boolean                  @default(true)
  note                     String?                  @db.VarChar(500)

  // Quan hệ nội cụm (Hỗ trợ đa hôn 1-N qua spouse_of_node_id + spouse_order — LÀM-01)
  parent_node_id           String?                  @db.VarChar(36)
  spouse_of_node_id        String?                  @db.VarChar(36)
  spouse_order             Int?                     @default(1)
  child_type               members_child_type?      @default(CON_DE)

  // Gợi ý đối chiếu sang Cây Chính hoặc Cụm Dự Bị khác (BỔ-02: phải khác tree_id hiện tại)
  hint_main_member_id      String?                  @db.VarChar(36)
  hint_provisional_node_id String?                  @db.VarChar(36)

  // Dấu vết hợp nhất vào Cây Chính (Giữ nguyên bản ghi sau MERGED để audit — LÀM-02)
  materialized_member_id   String?                  @db.VarChar(36)
  merged_at                DateTime?                @db.Timestamptz(6)

  // Relations đầy đủ (BỔ-01)
  tree                     provisional_trees        @relation(fields: [tree_id], references: [id], onDelete: Cascade, map: "fk_ptn_tree")
  parentNode               provisional_tree_nodes?  @relation("ProvisionalNodeParent", fields: [parent_node_id], references: [id], onDelete: SetNull, map: "fk_ptn_parent_node")
  childNodes               provisional_tree_nodes[] @relation("ProvisionalNodeParent")
  spouseOfNode             provisional_tree_nodes?  @relation("ProvisionalNodeSpouse", fields: [spouse_of_node_id], references: [id], onDelete: SetNull, map: "fk_ptn_spouse_node")
  spouses                  provisional_tree_nodes[] @relation("ProvisionalNodeSpouse")
  hintMainMember           members?                 @relation("ProvisionalNodeHintMain", fields: [hint_main_member_id], references: [id], onDelete: SetNull, map: "fk_ptn_hint_main")
  hintProvisionalNode      provisional_tree_nodes?  @relation("ProvisionalNodeCrossHint", fields: [hint_provisional_node_id], references: [id], onDelete: SetNull, map: "fk_ptn_hint_prov")
  referencedByNodes        provisional_tree_nodes[] @relation("ProvisionalNodeCrossHint")
  materializedMember       members?                 @relation("ProvisionalNodeMaterialized", fields: [materialized_member_id], references: [id], onDelete: SetNull, map: "fk_ptn_materialized")

  @@index([tenant_id, tree_id], map: "idx_ptn_tenant_tree")
  @@index([tenant_id, full_name, tree_id], map: "idx_ptn_tenant_name_tree") // BỔ-03
  @@index([hint_main_member_id], map: "idx_ptn_hint_main")
  @@index([hint_provisional_node_id], map: "idx_ptn_hint_prov")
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

## 5. Quy tắc Nghiệp vụ & Ràng buộc Kỹ thuật Cốt Lõi

### 5.1. Quy tắc Chống Vòng Lặp Gợi Ý (`Anti-Circular Hint` — `BỔ-02`)
1. **Khóa cùng cụm (`Same-Tree Guard`):** Khi lưu hoặc cập nhật node trong `provisional_tree_nodes`, Service bắt buộc kiểm tra `hintProvisionalNode.tree_id !== currentNode.tree_id` và `hintProvisionalNode.tree.status === 'VERIFIED_CLUSTER'`. Nếu vi phạm, trả về lỗi `HTTP 400 INVALID_CROSS_CLUSTER_HINT`.
2. **Kiểm tra đồ thị có hướng không chu trình (`Cluster DAG Check`):** Khi nối nhiều cụm dự bị với nhau hoặc trước khi chuyển cụm sang `READY_FOR_GATE2`, Service duyệt chuỗi `hint_provisional_node_id` để đảm bảo không tồn tại vòng lặp `Cluster A -> Cluster B -> Cluster A` (`CIRCULAR_CLUSTER_HINT`).

### 5.2. Quy tắc Kế thừa Quyền Cụm Dự Bị (`is_alive` Fallback)
- Áp dụng thống nhất hàm `resolveEffectiveOwner()` từ `ARCH-SPEC-RBAC-REBAC-2026-V1.3`: nếu người tạo cụm dự bị (`provisional_trees.created_by_member_id`) qua đời (`members.is_alive == false`) hoặc tài khoản bị vô hiệu hóa, quyền quản trị và gắn điểm nối `EP` cho cụm `VERIFIED_CLUSTER` tự động kế thừa cho `TRUONG_CHI` / `BIEN_SOAN` / `TRUONG_HO`.

### 5.3. Quy tắc Cửa 2: Ghi sổ `members`, `marriages`, `parentages` & `Source Tier`
Khi Trưởng họ bấm **Phê duyệt & Ghi sổ** tại Cửa 2 (`executeGate2DbMutation`), hệ thống thực thi một giao dịch nguyên tử (ACID Transaction) kèm `pg_advisory_xact_lock`:
1. **Kiểm tra bất biến:** Chặn commit nếu `UN_EP` thiếu `resolved_anchor_member_id`, phát hiện chu trình tổ tiên (`Cycle Detection Fail-Closed`), hoặc vi phạm `Maker != Checker` (trừ trường hợp chỉ có duy nhất 1 người giữ quyền Cửa 2 trong `tenant_id` và có nhập `review_note` + log `self_approved: true`).
2. **Tạo thực thể Cây Chính:** Tạo `members` (gán `created_by_member_id = submitter.member_id`), tạo `marriages` cho các cặp `spouse_of_node_id` (sắp theo `spouse_order`), và cập nhật `materialized_member_id` + `merged_at` trên từng `provisional_tree_nodes`.
3. **Sinh `Citation` & Ghi `parentages` theo `Source Tier` (`FTDI v1.0.5`):**
   - Xác định `Source` và `Source Tier` của người nộp (`Tier 2: BRANCH_HEAD_ATTESTED` nếu là Trưởng chi; `Tier 3: DELEGATED_INFORMANT` nếu là `MX` qua `grant.default_source_id`; `Tier 4: SELF_REPORTED` nếu tự khai).
   - Tạo `citations` (`locator = 'MFO_TICKET::<ticket_id>'`), ghi quan hệ vào `parentages` (`primary_citation_id = citation.id`) và `evidence_links` (`relation_role = 'supports'`).
   - Nếu phát hiện xung đột với quan hệ đã có, áp dụng quy tắc phân xử theo `Source Tier` của `SelectionPolicy` (hoặc gắn cờ `UNRESOLVED_CONFLICT` nếu đồng hạng Tier).
4. **Hợp nhất trạng thái & Tính lại đời:** Chuyển `provisional_trees.status = MERGED`, tăng `used_count` trên grant (nếu có) và chạy `GENERATION_RECOMPUTE`.

---

## 6. Ví dụ Minh họa Thực tế (End-to-End Scenarios)

### Ví dụ 1: Dòng họ "lỗ chỗ" dựng nhiều cụm vào Kho Dự Bị (`provisional_trees`) không qua Cửa 2
- **Bối cảnh:** Họ Vũ mới lập chỉ biết Thủy tổ (Đời 1) và 2 cụm rời rạc ở Đời 5–7 (`Cụm 1`) và Đời 8–10 (`Cụm 2`, trong đó cụ Tổ Cụm 2 có 2 vợ: bà cả và bà hai). Admin cấp cho anh Vũ Văn M (`MX`) grant `UNANCHORED_5L` với `quota = NULL`.
- **Diễn biến:**
  1. Anh M vẽ `Cụm 1` và `Cụm 2` (sử dụng `spouse_of_node_id` + `spouse_order = 1, 2` cho 2 bà vợ). Cửa 1 thẩm định tư liệu và bấm **"Xác nhận lưu Kho Cụm Dự Bị"** $ightarrow$ cả 2 cụm lưu trong `provisional_trees` với `status = VERIFIED_CLUSTER`. Cửa 2 hoàn toàn không bị làm phiền.
  2. Một tháng sau, anh M tìm được tư liệu nối `Cụm 2` vào `Cụm 1` (hệ thống kiểm tra Anti-Circular Hint hợp lệ) và tìm được mộ bia nối `Cụm 1` vào hậu duệ Đời 4 của Thủy tổ.
  3. Trưởng chi điền `resolved_anchor_member_id` $ightarrow$ cụm chuyển sang `READY_FOR_GATE2` $ightarrow$ Trưởng họ duyệt Cửa 2: toàn bộ `members`, `marriages` (2 bà vợ) và `parentages` (kèm `Citation` `Tier 3` của anh M) được ghi sổ vào Cây Chính; các bản ghi `provisional_tree_nodes` được giữ nguyên kèm `materialized_member_id` và `merged_at` để kiểm toán.

### Ví dụ 2: Trưởng chi khai báo cuốn chiếu toàn Chi 1 dài 11 đời (`ANCHORED_SUBTREE` — `Bypass Gate 1`)
- **Bối cảnh:** Ông Nguyễn Văn T giữ chức danh `TRUONG_CHI` của Chi 1 (`branches.origin_member_id = EP_Chi1`).
- **Diễn biến:** Ông T mở Canvas ở chế độ `ANCHORED_SUBTREE`: Đợt 1 vẽ Đời 0 (`EP_Chi1`) đến Đời 4; Đợt 2 chọn người ở Đời 4 làm Đời 0 mới vẽ tiếp Đời 5..8; Đợt 3 vẽ Đời 8..11. Vì ông T chính là Trưởng chi của Chi 1, cả 3 phiếu đều đi thẳng lên Cửa 2 (`Bypass Gate 1`) để Trưởng họ kiểm tra trùng lặp chéo chi và ghi sổ với nguồn `Tier 2: BRANCH_HEAD_ATTESTED`.

---

## 7. Danh mục API & Checklist Triển khai Kỹ thuật

| Thành phần / Endpoint | Phương thức | Trách nhiệm Kỹ thuật (`V2.3 Final`) |
| :--- | :---: | :--- |
| `AuthorityScopeService` | Backend Core | Giải quyền 4 tầng (RBAC V1.3), trả về 5 ngữ cảnh Seed Context, `AllowedScope(EU)` và fallback `resolveEffectiveOwner()` khi `is_alive = false`. |
| `GET /api/mfo/plans/seed-context` | `GET` | Trả về `mode` (1 trong 5 chế độ), `lockedAnchorMember`, `allowedRootIds`, và danh sách cụm `VERIFIED_CLUSTER` của user (nếu có). |
| `GET /api/members` & `/api/provisional-trees/search` | `GET` | Giới hạn kết quả tìm kiếm theo `AllowedScope(EU)`; cho phép `MX` tìm đối chiếu trên cả Cây Chính và Kho Cụm Dự Bị `VERIFIED_CLUSTER`. |
| `POST /api/provisional-trees/:id/verify-gate1` | `POST` | Cửa 1 xác nhận tính hợp lệ của cụm `UN_EP` (kèm kiểm tra Anti-Circular Hint) và lưu kho `VERIFIED_CLUSTER` mà không đẩy sang Cửa 2. |
| `POST /api/provisional-trees/:id/attach-anchor` | `POST` | Gắn `resolved_anchor_member_id` (`Solid Box`) khi tìm thấy mắt xích nối, kiểm tra DAG không chu trình và chuyển cụm sang `READY_FOR_GATE2`. |
| `POST /api/mfo/plans/:id/gate2-commit` | `POST` | Transaction Cửa 2: kiểm tra `Maker != Checker` & Cycle Detection, ghi sổ `members` (`created_by_member_id`) + `marriages`, sinh `Citation` theo `Source Tier`, ghi `parentages`, cập nhật `merged_at` trên `provisional_tree_nodes` và chạy `GENERATION_RECOMPUTE`. |

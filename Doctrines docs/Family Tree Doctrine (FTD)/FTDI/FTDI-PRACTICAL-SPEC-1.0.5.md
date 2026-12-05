# FTDI-Practical-Spec v1.0.5
## Đặc tả thực chiến — Family Tree Core Engine (myclan.com.vn)

**Mã tài liệu:** FTDI-PRACTICAL-SPEC-1.0.5  
**Ngày:** 2026-12-05  
**Trạng thái:** Thực chiến — Đồng bộ với `ARCH-SPEC-RBAC-REBAC-2026-V1.3`  
**Nền tảng:**  
- TFD-CORE-APPROVAL-1.0.0  
- MYCLAN-FTD-TFD-ALIGNMENT-REPORT-2.0.0-FINAL  
- FT-DOCTRINE-SPEC 2.1.0-draft  
- Gap Report 1.2.0-FINAL  
- BFA-Branch-Family-Doctrine-v1.3.1 + HandOver RP/OP (CLOSED)  
- ARCH-SPEC-RBAC-REBAC-2026-V1.3 (SSOT Phân quyền, Sở hữu dữ liệu & Ủy quyền khai báo)

**Đối tượng:** Backend, Frontend, Data, AI coding agents  

> Tài liệu này là bản cô đọng để triển khai. Khi có mâu thuẫn với tài liệu gốc → ưu tiên TFD Core Approval + Alignment Report.  
> **v1.0.4:** Làm rõ 3 điểm kỹ thuật triển khai: composite FK trên `members`, chiến lược Mapper cho OP, và relation của `primary_citation_id`.  
> **v1.0.5:** Đồng bộ hoàn chỉnh với `ARCH-SPEC-RBAC-REBAC-2026-V1.3`: (1) Chuẩn hóa người được ủy quyền (`MX`) là `Source` (`DELEGATED_INFORMANT`) và tự động sinh `Citation` / `EvidenceLink` tại MFO Gate 2; (2) Bổ sung cơ chế xử lý đa cụm chưa nối (`Multi-Cluster Provisional Graph`) cho dòng họ đứt đoạn ("lỗ chỗ"); (3) Bổ sung thứ bậc ưu tiên nguồn (`Source Tier`) vào `SelectionPolicy`.

---

## 1. Bảng Thuật ngữ và Từ viết tắt (Glossary & Acronyms)

| Thuật ngữ / Viết tắt | Tên đầy đủ / Ý nghĩa | Định nghĩa chuẩn hóa trong Family Tree Core Engine |
| :--- | :--- | :--- |
| **SSOT** | Single Source of Truth | Bảng hoặc trường dữ liệu được quy định làm nguồn chân lý duy nhất để suy diễn quan hệ phả hệ, quyền hạn hoặc trạng thái nghiệp vụ. |
| **MX** | Member X (Người được ủy quyền không chức danh) | Thành viên (New EU hoặc EEU) không giữ chức danh Trưởng chi/Trưởng họ nhưng nắm giữ phả liệu của chi/cụm và được Admin cấp quyền qua `profile_edit_grants`. |
| **EP (EP1 / EP2)** | Entry Point (Điểm neo) | Thành viên đã có trên Cây Chính dùng làm gốc xuất phát. `EP1` do người khai đề xuất và Admin duyệt; `EP2` do Admin chủ động chỉ định. |
| **UN_EP** | Unanchored Entry Point | Nhánh hoặc cụm phả hệ chưa xác định được mắt xích nối lên Thủy tổ / Cây Chính; lưu ở trạng thái dự bị (`PROVISIONAL`) chờ đối chiếu và chốt `EP`. |
| **ANCHORED_SUBTREE** | Mở rộng nhánh có điểm neo (> 5L) | Chế độ cho phép Trưởng chi hoặc `MX` khai báo cuốn chiếu nhiều cụm 5L nối tiếp nhau đi xuống từ một `EP` đã chỉ định, không giới hạn 5 đời. |
| **Multi-Cluster Graph** | Đồ thị đa cụm dự bị | Tập hợp nhiều cụm 5L rời rạc của một dòng họ đứt đoạn ("lỗ chỗ"), được lưu cô lập ở trạng thái `PROVISIONAL` trước khi chốt mắt xích hợp nhất lên Cây Chính. |
| **Source** | Nguồn sử liệu / Người cung cấp | Tư liệu cổ, gia phả giấy hoặc **người được ủy quyền khai báo (`MX`)** cung cấp khẳng định phả hệ. |
| **Citation** | Trích dẫn định vị | Vị trí cụ thể trong một `Source` (ví dụ: số trang gia phả, hoặc mã phiếu duyệt `MFO_TICKET::<id>`). |
| **SelectionPolicy** | Chính sách chọn lọc cây chính | Bộ quy tắc xác định khẳng định nào được chiếu lên Primary Tree dựa trên trạng thái duyệt và thứ bậc tin cậy của `Source`. |

---

## 2. Mục tiêu thực chiến

Xây dựng **Family Tree Core Engine** cho myclan.com.vn với các yêu cầu bắt buộc:

1. Một người = một bản ghi `members` (không nhân bản vì nhiều vị trí hiển thị).
2. Quan hệ cha/mẹ–con được quản lý bằng bảng `parentages` độc lập (nguồn sự thật mới).
3. Hỗ trợ Claim / tranh chấp lịch sử (không ghi đè).
4. Primary Tree chỉ lấy quan hệ đã chọn theo **SelectionPolicy** có định danh và thứ bậc nguồn (`Source Tier`).
5. Cycle detection **fail-closed** + advisory lock theo tenant.
6. Tách biệt dữ liệu gốc và projection (RenderNode/RenderEdge).
7. Tuân thủ quy tắc Việt Nam (đời, chi/phái, tên, thứ tự) theo TFD-201.
8. Mọi khẳng định quan trọng phải truy nguyên được về `Source` / `Citation` (theo TFD-301), bao gồm cả dữ liệu do người được ủy quyền (`MX`) khai báo qua MFO.
9. Cô lập an toàn các cụm chưa nối điểm neo (`Multi-Cluster Provisional Graph`) của dòng họ đứt đoạn ("lỗ chỗ") khỏi Cây Chính cho đến khi chốt được mắt xích nối lên Thủy tổ.
10. **Không phá vỡ** các luồng Login, Register Process (RP) và Onboarding Process (OP) đã đạt UAT và đóng pha (CLOSED).

**Phương án triển khai:** Progressive Cutover với Backward Compatibility (không Clean Bootstrap tuyệt đối).

---

## 3. Hợp đồng ngữ nghĩa (bắt buộc)

Theo FT-DOCTRINE-SPEC 2.1.0, các khái niệm sau **PHẢI** được phân biệt:

| Khái niệm | Ý nghĩa | Không được nhầm với |
|-----------|---------|---------------------|
| **Source** | Tư liệu / gia phả giấy / **người cung cấp được ủy quyền (`MX`)** | Phát biểu cụ thể |
| **Citation** | Vị trí cụ thể trong Source (trang sách hoặc `MFO_TICKET::<id>`) | Bản thân nguồn |
| **Claim** | Phát biểu nghiệp vụ/UI có thể truy nguyên | Bằng chứng hoặc kết luận |
| **Assertion** | Mệnh đề có cấu trúc (quan hệ, sự kiện, thuộc tính) | Claim (tương đương nghiệp vụ, khác cấu trúc) |
| **EvidenceAssessment** | Đánh giá chất lượng / hỗ trợ / phản bác của chứng cứ | Trạng thái review |
| **Conclusion** | Kết luận có phạm vi, thời điểm, người chịu trách nhiệm | Giá trị hiển thị |
| **SelectionPolicy** | Quy tắc chọn Claim nào được dùng trong projection | Kết luận lịch sử tuyệt đối |

**Nguyên tắc:**
- `review_status = ACCEPTED` **không** tự đủ để chọn vào Primary Tree khi có xung đột.
- SelectionPolicy không sửa/xóa Claim, Source, Citation hoặc EvidenceAssessment gốc.
- Không gộp bốn vai trò Claim / EvidenceAssessment / Conclusion / SelectionPolicy vào một status field.
- Quyền sở hữu vận hành (`members.created_by_member_id` trong `ARCH-SPEC-RBAC-REBAC-2026-V1.3`) tách biệt với nguồn sử liệu (`sources.created_by` & `citations.source_id`).

---

## 4. Mô hình lõi & Chính sách Chọn lọc

### 4.1 Các lớp

| Lớp | Thực thể | Bảng chính | Ghi chú |
|-----|----------|------------|---------|
| **Person** | Cá nhân | `members` | UUID ổn định; lưu `created_by_member_id` để kiểm soát phạm vi sửa |
| **Relationship** | Quan hệ dọc + ngang | `parentages` + `marriages` | Nguồn sự thật quan hệ (mới) |
| **Source & Evidence** | Nguồn, trích dẫn, chứng cứ | `sources`, `citations`, `evidence_links` | Truy nguyên tới cả tư liệu lẫn người ủy quyền `MX` |
| **Provisional Cluster** | Nhánh/cụm dự bị chưa nối | `branches` (`status = PROVISIONAL`) | Cô lập các cụm `UN_EP` của dòng họ "lỗ chỗ" trước khi ghép |
| **Projection** | Hiển thị | RenderNode / RenderEdge | Derived theo `SelectionPolicy` |
| **Governance** | Policy, audit | `selection_policies`, `audit_logs` | Có version & truy vết |
| **Legacy (tạm thời)** | Tương thích ngược | `members.father_id`, `members.mother_id`, `members.child_type` | Deprecated, giữ song song giai đoạn chuyển đổi |

### 4.2 Parentage

```text
Parentage = (parent_id, child_id, relationship_type, union_id?, review_status, is_selected_for_lineage, primary_citation_id?)
```

**relationship_type** (core V1): `BIOLOGICAL`, `ADOPTIVE`, `FOSTER`, `STEPCHILD`, `OTHER`.

### 4.3 SelectionPolicy & Thứ bậc Tin cậy Nguồn (v1.0.5)

Mọi projection **PHẢI** gắn với một SelectionPolicy có `policy_id`, `version`, phạm vi (`Scope`) và tiêu chí giải quyết xung đột.

**Quy tắc lọc Cây Chính (Primary Tree Rule):**

```text
review_status = ACCEPTED
AND is_selected_for_lineage = true
AND deleted_at IS NULL
AND member.branch.status IN ('MERGED', 'APPROVED') -- Không chiếu cụm PROVISIONAL chưa nối lên Cây Chính
AND không có xung đột chưa được policy giải quyết
```

**Thứ bậc ưu tiên nguồn (`Source Tier`) khi có nhiều Claim `ACCEPTED` giao nhau:**

| Cấp độ (`Tier`) | Loại nguồn (`sources.source_type`) | Mô tả nghiệp vụ |
| :---: | :--- | :--- |
| **Tier 1 (Cao nhất)** | `CLAN_CANONICAL_BOOK` | Gia phả gốc / Thần phả / Văn bia cổ đã được Hội đồng gia tộc chuẩn y. |
| **Tier 2** | `BRANCH_HEAD_ATTESTED` | Khai báo do Trưởng chi / Trưởng ngành đương nhiệm (`member_offices`) xác nhận. |
| **Tier 3** | `DELEGATED_INFORMANT` | Khai báo của thành viên được ủy quyền (`MX` qua `profile_edit_grants`) kèm phả liệu đi kèm. |
| **Tier 4** | `SELF_REPORTED` | Thành viên tự khai báo nhánh gia đình trực tiếp của mình. |

- Nếu hai khẳng định `ACCEPTED` thuộc **hai Tier khác nhau** -> `SelectionPolicy` chọn khẳng định thuộc Tier cao hơn làm nhánh hiển thị chính (`is_selected_for_lineage = true`), giữ khẳng định còn lại ở trạng thái lịch sử (`is_selected_for_lineage = false`) để đối chiếu.
- Nếu hai khẳng định `ACCEPTED` **đồng hạng Tier** mà mâu thuẫn -> trả về `UNRESOLVED_CONFLICT` để Cửa 2 / Hội đồng gia tộc phân xử thủ công (tuyệt đối không tự chọn theo thời gian nhập).

---

## 5. Xử lý Đa cụm Dự bị cho Dòng họ "Lỗ chỗ" (`Multi-Cluster Provisional Graph`)

### 5.1 Bối cảnh Nghiệp vụ
Thực tế nhiều dòng họ mới khởi tạo chỉ biết rõ Thủy tổ (Đời 1) và một số cụm chi phái rời rạc ở Đời 5–7, Đời 8–10, Đời 9–12... (bị đứt đoạn tư liệu ở Đời 2–4). Theo `ARCH-SPEC-RBAC-REBAC-2026-V1.3`, Admin có thể cấp cho người biên soạn (`MX`) grant `UNANCHORED_5L` với `quota = N` hoặc `quota = NULL` (không giới hạn số cụm).

### 5.2 Quy tắc Kỹ thuật Cô lập & Hợp nhất Cụm
1. **Khởi tạo cụm dự bị:** Mỗi lô `UN_EP` khi qua Cửa 2 sẽ tạo một bản ghi `branches` với `status = PROVISIONAL` và `origin_member_id = NULL` (hoặc trỏ tới người cao nhất trong nội bộ cụm đó).
2. **Bảo toàn quan hệ nội cụm:** Các thành viên và quan hệ `parentages` bên trong cụm được ghi sổ đầy đủ kèm `primary_citation_id` trỏ tới `Source` của `MX`, nhưng đánh dấu `is_selected_for_lineage = false` trên Cây Chính cho đến khi cụm được ghép nối.
3. **Hợp nhất lên Cây Chính (`Cluster Merge & Generation Recompute`):**
   - Khi tìm được mắt xích nối cụm `PROVISIONAL` vào một thành viên chính thức trên Cây Chính (`Solid Box`), Admin thực hiện thao tác ghép cụm: tạo quan hệ `parentages` nối mắt xích, chuyển `branches.status = MERGED`, bật `is_selected_for_lineage = true` cho các cạnh hợp lệ và kích hoạt job `GENERATION_RECOMPUTE` để tính lại số đời chuẩn xác cho toàn bộ con cháu trong cụm.

---

## 6. Chiến lược chuyển đổi (Cutover) & Khớp nối MFO Gate 2

### 6.1 Nguyên tắc bảo vệ
- **Tôn chỉ Q1:** Không phá vỡ các máy Registration (RP) và Onboarding (OP) đã hoàn thành (`CLOSED`).
- Không drop ngay `members.father_id`, `members.mother_id`, `members.child_type`.

### 6.2 Giai đoạn chuyển đổi

| Giai đoạn | Hành động | Mục tiêu |
|-----------|-----------|----------|
| **G0** | Tạo bảng `parentages`, `sources`, `citations`, `evidence_links` + cột `default_source_id` trên `profile_edit_grants` | Không ảnh hưởng luồng cũ |
| **G1** | Script migration: chuyển `father_id`/`mother_id` hiện có → `parentages` (`BIOLOGICAL`, `ACCEPTED`, `is_selected_for_lineage = true`) | Bảo toàn dữ liệu hiện có |
| **G2** | Dual-write / Mapper: MFO Gate 2 và OP ghi cả legacy + `parentages` + tự động sinh `Citation` từ `MX` | Đồng bộ 100% quan hệ & nguồn |
| **G3** | Đọc Primary Tree từ `parentages` (`SelectionPolicy` + `Source Tier`) | Graph Engine hoạt động |
| **G4** (sau) | Đánh dấu deprecated các cột legacy; chỉ xóa khi đã xác nhận không còn consumer | Dọn dẹp |

### 6.3 Khớp nối MFO Gate 2 với Người được ủy quyền (`MX` -> `Source` / `Citation`) (v1.0.5)

Khi Admin bấm Duyệt và ghi sổ ở Cửa 2 (`executeGate2DbMutation` trong `mfo.service.js`):

1. **Tạo / cập nhật `members`:** Gán `created_by_member_id = submitter.member_id` theo `ARCH-SPEC-RBAC-REBAC-2026-V1.3`.
2. **Xác định `Source` của người nộp:**
   - Nếu phiếu được lập dưới quyền một `profile_edit_grants` có `default_source_id` (tức người được ủy quyền `MX` với `source_type = 'DELEGATED_INFORMANT'`), lấy `sourceId = grant.default_source_id`.
   - Nếu là thành viên tự khai báo nhánh trực tiếp (không qua grant ủy quyền), sử dụng/tạo `Source` mặc định của thành viên (`source_type = 'SELF_REPORTED'`).
3. **Tạo `Citation` cho đợt duyệt (`MFO Ticket`):**
   - Insert một bản ghi vào `citations`: `source_id = sourceId`, `locator = 'MFO_TICKET::' + ticket.id`, `note = ticket.lot_title`.
4. **Ghi sổ `parentages` & `evidence_links`:**
   - Insert vào `parentages` theo `child_type` đã kê khai (`relationship_type` mặc định `BIOLOGICAL`), gán `review_status = ACCEPTED`, `primary_citation_id = citation.id`, và `is_selected_for_lineage = (lotMode === 'ANCHORED')`.
   - Insert bản ghi tương ứng vào `evidence_links` (`citation_id = citation.id`, `target_type = 'parentage'`, `target_id = parentage.id`, `relation_role = 'supports'`).

### 6.4 Onboarding Process (OP), Login và Register Process (RP)
- **OP:** Đồng bộ sang `parentages` bằng **Service Mapper** trong Node.js (không dùng Trigger PostgreSQL) để inject `changed_by`, `review_status = ACCEPTED` và audit log.
- **Login & RP:** Không bị ảnh hưởng.

---

## 7. Ví dụ Minh họa Thực tế (End-to-End Scenarios)

### Ví dụ 1: Khai báo cuốn chiếu > 5L của `MX` & Tự động sinh `Source` / `Citation`
- **Bối cảnh:** Anh Trần Văn X (`MX`) được Trưởng họ cấp `profile_edit_grants` (`scope = SUBTREE_EXPAND`, `target_member_id = EP_Chi2`) để nhập cuốn gia phả cổ Chi 2 dài 9 đời. Khi cấp grant, hệ thống tự động tạo `Source` (`id = SRC_MX_CHI2`, `source_type = 'DELEGATED_INFORMANT'`, `title = 'Khai báo ủy quyền của Trần Văn X - Gia phả Chi 2'`).
- **Diễn biến:**
  1. **Đợt 1 (Đời 0..4):** Anh X nộp phiếu `MFO_101`. Tại Cửa 2, hệ thống tạo `Citation` (`id = CIT_101`, `source_id = SRC_MX_CHI2`, `locator = 'MFO_TICKET::MFO_101'`), ghi 15 quan hệ vào `parentages` với `primary_citation_id = CIT_101` và `is_selected_for_lineage = true`.
  2. **Đợt 2 (Đời 4..8):** Anh X chọn một hậu duệ ở Đời 4 làm Đời 0 mới và nộp phiếu `MFO_102`. Hệ thống tạo `Citation` (`CIT_102`) trỏ cùng về `SRC_MX_CHI2` và nối tiếp cây lên tới Đời 8.

### Ví dụ 2: Giải quyết xung đột bằng `Source Tier` trong `SelectionPolicy`
- **Bối cảnh:** Trong nhánh Chi 2 vừa nhập, `MX` khai cụ Nguyễn Văn M là con của ông A (`parentage P1`, `Tier 3: DELEGATED_INFORMANT`, `ACCEPTED`). Sau đó Ban biên soạn tìm thấy bản dịch Gia phả cổ (`Tier 1: CLAN_CANONICAL_BOOK`) ghi cụ M là con của ông B (`parentage P2`, `ACCEPTED`).
- **Diễn biến:** `SelectionPolicy` so sánh `Tier 1 > Tier 3`, tự động đặt `P2.is_selected_for_lineage = true` (chiếu lên Cây Chính) và `P1.is_selected_for_lineage = false` (vẫn giữ nguyên trong CSDL kèm `CIT_101` để hậu thế tra cứu lịch sử).

### Ví dụ 3: Hợp nhất cụm dự bị (`PROVISIONAL`) của dòng họ "lỗ chỗ"
- **Bối cảnh:** Họ Phạm chỉ biết Thủy tổ (Đời 1) và một cụm 12 người ở Đời 6–8 (`Cụm B`). Anh Y được cấp grant `UNANCHORED_5L` (`quota = NULL`) dựng `Cụm B`.
- **Diễn biến:**
  1. Cửa 2 duyệt `Cụm B` dưới dạng nhánh `PROVISIONAL`: các quan hệ trong `Cụm B` có `primary_citation_id` của anh Y nhưng `is_selected_for_lineage = false` nên chưa làm rối Cây Chính.
  2. Hai tháng sau tìm được mộ bia xác nhận cụ Đời 6 của `Cụm B` là cháu nội cụ Đời 4 trên Cây Chính. Admin thực hiện ghép nối -> `Cụm B` chuyển sang `MERGED`, bật `is_selected_for_lineage = true` và `GENERATION_RECOMPUTE` tự động cập nhật đúng số đời 6–8 cho toàn bộ 12 người.

---

## 8. Schema Source, Citation & Parentages (Target)

### 8.1 Source / Citation / Evidence

```prisma
model sources {
  id                     String                         @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id              String                         @db.VarChar(36)
  title                  String                         @db.VarChar(500)
  source_type            String                         @db.VarChar(50) // CLAN_CANONICAL_BOOK | BRANCH_HEAD_ATTESTED | DELEGATED_INFORMANT | SELF_REPORTED
  description            String?                        @db.Text
  root_generation_offset Int                            @default(0)
  created_at             DateTime                       @default(now()) @db.Timestamptz(6)
  created_by             String?                        @db.VarChar(36)

  tenants                tenants                        @relation(fields: [tenant_id], references: [id], onDelete: Restrict)
  citations              citations[]
  generation_assertions  member_generation_assertions[]
  delegated_grants       profile_edit_grants[]          @relation("GrantDefaultSource")

  @@index([tenant_id])
  @@map("sources")
}

model citations {
  id             String           @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id      String           @db.VarChar(36)
  source_id      String           @db.VarChar(36)
  locator        String?          @db.VarChar(500) // VD: "Trang 14, Quyển Thượng" hoặc "MFO_TICKET::<ticket_id>"
  note           String?          @db.Text
  created_at     DateTime         @default(now()) @db.Timestamptz(6)

  tenants        tenants          @relation(fields: [tenant_id], references: [id], onDelete: Restrict)
  sources        sources          @relation(fields: [source_id], references: [id], onDelete: Restrict)
  parentages     parentages[]
  evidence_links evidence_links[]

  @@index([tenant_id])
  @@index([source_id])
  @@map("citations")
}

model evidence_links {
  id            String    @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id     String    @db.VarChar(36)
  citation_id   String    @db.VarChar(36)
  target_type   String    @db.VarChar(50) // parentage, event, name...
  target_id     String    @db.VarChar(36)
  relation_role String    @db.VarChar(50) // supports, contradicts, contextual
  note          String?   @db.Text
  created_at    DateTime  @default(now()) @db.Timestamptz(6)

  tenants       tenants   @relation(fields: [tenant_id], references: [id], onDelete: Restrict)
  citations     citations @relation(fields: [citation_id], references: [id], onDelete: Restrict)

  @@index([tenant_id])
  @@index([citation_id])
  @@index([target_type, target_id])
  @@map("evidence_links")
}
```

### 8.2 Parentages (Khớp nối `primary_citation_id`)

```prisma
model parentages {
  id                      String              @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id               String              @db.VarChar(36)

  parent_id               String              @db.VarChar(36)
  child_id                String              @db.VarChar(36)

  relationship_type       parentage_type      @default(BIOLOGICAL)
  union_id                String?             @db.VarChar(36)

  review_status           claim_review_status @default(ACCEPTED)
  certainty               Decimal?            @db.Decimal(3, 2)
  is_selected_for_lineage Boolean             @default(true)
  note                    String?             @db.VarChar(500)
  primary_citation_id     String?             @db.VarChar(36)
  metadata                Json?               @default("{}")

  created_at              DateTime?           @default(now()) @db.Timestamptz(6)
  updated_at              DateTime?           @default(now()) @updatedAt @db.Timestamptz(6)
  changed_by              String?             @db.VarChar(36)
  deleted_at              DateTime?           @db.Timestamptz(6)

  tenants                 tenants             @relation(fields: [tenant_id], references: [id], onDelete: Restrict)
  parent                  members             @relation("ParentageAsParent", fields: [parent_id], references: [id], onDelete: Restrict)
  child                   members             @relation("ParentageAsChild", fields: [child_id], references: [id], onDelete: Restrict)
  union                   marriages?          @relation(fields: [union_id], references: [id], onDelete: SetNull)
  modifier                users?              @relation(fields: [changed_by], references: [id], onDelete: NoAction)
  primaryCitation         citations?          @relation(fields: [primary_citation_id], references: [id], onDelete: SetNull)

  @@unique([tenant_id, parent_id, child_id, relationship_type, review_status], map: "uq_parentage_assertion")
  @@index([tenant_id, child_id, review_status, is_selected_for_lineage], map: "idx_parentage_tree_lookup")
  @@index([parent_id])
  @@index([child_id])
  @@index([union_id])
  @@index([primary_citation_id])
  @@index([deleted_at])
  @@map("parentages")
}
```

---

## 9. Safety Contract & Acceptance Criteria (V1.0.5)

### 9.1 Safety Contract
- **Cycle Detection (Fail-Closed):** `ACYCLIC_CONFIRMED` mới được commit; `CYCLE_DETECTED` hoặc `VALIDATION_INCOMPLETE` chặn commit ngay lập tức.
- **Advisory Lock theo Tenant:** `SELECT pg_advisory_xact_lock(hashtext('topology:' || tenant_id))` với `lock_timeout = '3s'`.
- **Provisional Isolation:** Không chiếu nhánh `PROVISIONAL` (`UN_EP` chưa chốt `EP`) lên Cây Chính.

### 9.2 Acceptance Criteria bổ sung cho v1.0.5
- [ ] Tạo được Parentage với các loại quan hệ chuẩn và truy nguyên qua `primaryCitation`.
- [ ] Khi Cửa 2 duyệt phiếu của người được ủy quyền (`MX`), hệ thống tự động tạo `Citation` trỏ tới `grant.default_source_id` (`DELEGATED_INFORMANT`) và gắn vào `parentages.primary_citation_id` + `evidence_links`.
- [ ] `SelectionPolicy` ưu tiên đúng thứ bậc `Source Tier` (`Tier 1 > Tier 2 > Tier 3 > Tier 4`) và trả về `UNRESOLVED_CONFLICT` khi đồng hạng mâu thuẫn.
- [ ] Nhiều cụm `PROVISIONAL` của dòng họ đứt đoạn được lưu cô lập an toàn và tự động chạy `GENERATION_RECOMPUTE` khi hợp nhất (`MERGED`) lên Cây Chính.
- [ ] Cycle detection, Advisory lock và regression test RP/OP/Login đạt 100%.

---

**Tài liệu này có hiệu lực thực chiến ngay và đồng bộ hoàn toàn với `ARCH-SPEC-RBAC-REBAC-2026-V1.3`.**

# 02 — Business Process tổng thể: NOP → Cửa hứng → MFO (5L Pipeline) → Cửa 1 → Cửa 2 → Cây Chính / Cụm Dự bị

[← 01](./01-VISION-AND-DOCTRINE.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [03 →](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md)

## 1. Sơ đồ tổng thể NOMP

```mermaid
flowchart TD
    classDef nop fill:#1e3a8a,stroke:#172554,color:#fff
    classDef hg fill:#fef08a,stroke:#ca8a04,color:#854d0e,font-weight:bold
    classDef g1 fill:#fef3c7,stroke:#d97706,color:#92400e
    classDef g2 fill:#eff6ff,stroke:#2563eb,color:#1e3a8a
    classDef core fill:#ecfdf5,stroke:#059669,color:#065f46,stroke-width:2px
    classDef prov fill:#fdf2f8,stroke:#be185d,color:#831843

    subgraph NOP ["A. NOP — New Onboarding Process (một tiến trình, không chia hai bước)"]
        A0[LP /auth<br/>Đăng nhập hoặc 'Đăng ký ngay']:::nop --> A1{3 nhánh đầu vào<br/>NOP-AMEND-001 v3.1.3}:::nop
        A1 -->|a: EEU đã login, HeaderSwitcher| A2[Pre-NOP Triage<br/>Câu 0 → Câu n]:::nop
        A1 -->|b: EEU dùng chung tài khoản| A1b[Quay về /auth Login<br/>rồi theo nhánh a]:::nop
        A1 -->|c: tài khoản mới / Guest| A2
        A1b --> A2
        A2 --> A3[FTBD theo CTX-01..06<br/>khai SPF + tiền nhân + anchor_spec]:::nop
        A3 --> A4[PR3 Rà soát<br/>PR3-Gate chống bot cho nhánh c]:::nop
        A4 --> A5[PR4: SUBMITTED / DISPUTED]:::nop
        A5 --> A6{Clan Admin /admin/approval<br/>DEDUP + đối chiếu điểm neo}:::nop
        A6 -->|NEEDS_REVISION 72h| A3
        A6 -->|DOWNGRADE_TO_ANC0| A7
        A6 -->|APPROVE| A7[Transaction APPROVE<br/>members DU_BI hoặc CHINH_THUC<br/>user_member_links + approved_ep_member_id<br/>xuất MFO_BOOTSTRAP_SEED]:::nop
    end

    A7 --> H

    subgraph HG ["B. Cửa hứng NOP → MFO (AMEND-MFO-2026-02-NOP-HANDOFF-GATE V1.2)"]
        H[Đọc anchor_level ?? anchor_spec.anchor_level ?? anchor_type<br/>seed trước, rồi spaf]:::hg
        H --> H2[Chuẩn hóa + map alias về ANC chuẩn]:::hg
        H2 --> H3{Thuộc ANC-0..4, ANC-ROOT?}:::hg
        H3 -->|Không| HX[Từ chối: INVALID_NOP_ANCHOR_LEVEL]:::hg
        H3 -->|Có| H4{Idempotency theo correlation_id / op_case_id}:::hg
        H4 -->|Đã có seed/plan| H4b[Trả kết quả hiện có]:::hg
        H4 -->|Chưa có| H5{ANC-0 thiếu granted_generation?}:::hg
        H5 -->|Thiếu| HY[Từ chối: GRANTED_GENERATION_REQUIRED]:::hg
        H5 -->|Đủ / không áp dụng| H6[Map → mfo_flow_id + lotMode<br/>Lưu bền vững mfo_flow_id vào seed payload<br/>Audit anchor gốc + mfo_flow_id + correlation_id]:::hg
    end

    H6 --> M0

    subgraph MFO ["C. MFO 5L Pipeline — Adaptive Two-Gate"]
        M0[Lập lô 5L Line 0..4<br/>DRAFT]:::g1 --> M1[Trình Cửa 1<br/>SUBMITTED_PLAN]:::g1
        M1 --> G1[CỬA 1: Elder / Trưởng chi<br/>duyệt khung ý đồ, đề xuất neo]:::g1
        G1 -->|CLAN_SETUP: auto-pass nếu đủ điều kiện theo handoff| G1OK
        G1 --> G1OK[plan_ok = true]:::g1
        G1OK -->|chưa đủ chi tiết| M2[PLAN_APPROVED → EU bổ sung tờ khai]:::g2
        G1OK -->|đủ 100% chi tiết - Adaptive| S2
        M2 --> S2[SUBMITTED_RESULT]:::g2
        S2 --> G2{CỬA 2: CLAN_ADMIN<br/>đọc lại mfo_flow_id đã lưu}:::g2
    end

    G2 -->|SELF_CLAIM / SPOUSE_ANCHOR / PARENT_ANCHOR / ANCESTOR_BRIDGE / CLAN_SETUP| C1[(Cây Chính<br/>members CHINH_THUC + parentages + marriages<br/>Citation MFO_TICKET)]:::core
    G2 -->|UNANCHORED_5L: không bắt resolvedAnchorMemberId<br/>Root Line 0 father/mother = null, generation = granted_generation, CHINH_THUC| C2[(Cụm nổi ANC-0 hợp lệ)]:::prov
    C2 -. CLAN_ADMIN gắn thủ công sau, tái dùng ANC-3 / ANC-4 .-> C1
```

## 2. Pha A — NOP

### 2.1. Chuỗi pha (NOP-BPA-001 v3.1.0 Mục 2, điều chỉnh bởi NOP-AMEND-001)

| Pha | Nội dung gốc v3.1.0 | Sau NOP-AMEND-001 v3.1.3 |
| :--- | :--- | :--- |
| LP (`/auth`) | Cổng xác thực hợp nhất (Identifier +84 + mật khẩu + Turnstile). "Đăng ký ngay" → PR1 | Nhánh (b)/(c): "Đăng ký ngay" mở thẳng Pre-NOP ở chế độ phiên cục bộ (DELTA-01) |
| PR1 | Đăng ký tài khoản + Turnstile + Anti-Bot | Sáp nhập thành chốt **PR3-Gate** ở cuối nhập liệu (v3.1.1 DELTA-01) |
| PR2 | Pre-NOP Triage (Câu 0 → Câu n) → FTBD (Vertical Row Accordion, form Atomic tái dùng SAMF). ANC-0 bắt buộc có Người giới thiệu | Nhánh (c) chỉ lưu `sessionStorage`, khóa "Lưu tạm lên máy chủ"; nhánh (a) và CTX-06 được lưu nháp lên DB (DELTA-02) |
| PR3 & PR4 | PR3 rà soát (Diff Highlight, Read-Back TTS); PR4 thông báo kết quả (SUBMITTED / DISPUTED / APPROVED "Vào MFO Sandbox") | PR3-Gate cho nhánh (c): mật khẩu + Turnstile + `hp_field`; nhánh (a) miễn xác thực lại (DELTA-03) |

### 2.2. Ba nhánh đầu vào (NOP-AMEND-001 v3.1.3 Mục 2)

| Nhánh | Bối cảnh | Quy tắc |
| :--- | :--- | :--- |
| (a) | EEU đã login qua `/auth` → Default Tenant → mở NOP từ HeaderSwitcher | Có JWT; mở khóa lưu nháp máy chủ (Optimistic Lock 409); miễn xác thực lại ở PR3-Gate |
| (b) | Bấm "Đăng ký ngay" nhưng là EEU muốn dùng chung tài khoản | Lưu Pre-NOP vào `sessionStorage`, điều hướng về `/auth?redirect=/onboarding/nop`; sau login quay lại theo nhánh (a) |
| (c) | Bấm "Đăng ký ngay", tạo tài khoản mới (Guest) | Local-Only; PR3-Gate bắt buộc Turnstile + `hp_field` + mật khẩu + Single SPAF Guard trước khi ghi DB |

### 2.3. Ngữ cảnh CTX-01..06

`NOP-DA-001` định nghĩa `application_context.ctx_code: 'CTX-01' | … | 'CTX-06'`, `type: 'MEMBER_JOIN' | 'MULTI_HOME_JOIN' | 'CLAN_SETUP'`, `mode: 'NEW_PROFILE' | 'SELF_CLAIM' | 'PROXY_REGISTER' | 'ROOT_INIT'`. Ý nghĩa từng CTX được ghi trong báo cáo kiểm toán `NOP/Bao_Cao_Kiem_Toan_Tuan_Thu_NOP_v3.1_Verified.xlsx` (Bảng 3) và UAT của `NOP-IP-001`:

| CTX | Ý nghĩa | type / mode | Ghi chú |
| :--- | :--- | :--- | :--- |
| CTX-01 | Xin gia nhập & khai báo mới | MEMBER_JOIN + NEW_PROFILE | Chọn dòng họ → SPF → tiền nhân & cách nối cây ANC-0..4 → người giới thiệu & liên hệ |
| CTX-02 | Nhận lại hồ sơ có sẵn trên cây | MEMBER_JOIN + SELF_CLAIM / ANC-1 | 3 câu hỏi gia mật; UAT-04 |
| CTX-03 | EEU khai hộ người thân | MEMBER_JOIN + PROXY_REGISTER | Chỉ mở cho EEU (INV-NOP-01) |
| CTX-04 | Thành viên đã duyệt xin vào thêm dòng họ khác | MULTI_HOME_JOIN | Kế thừa SPF gốc (UAT-06) |
| CTX-05 | Sáng lập dòng họ mới | CLAN_SETUP + ROOT_INIT / ANC-ROOT | Bắt buộc cả SĐT & Email (INV-NOP-05) |
| CTX-06 | Bổ sung hồ sơ theo góp ý Ban Quản trị | NEEDS_REVISION | Vào thẳng FTBD khi `isRevision === true` |

### 2.4. Thẩm định của Clan Admin tại `/admin/approval`

1. **DEDUP** (`NOP_Amendment_DEDUP-Final` v1.5): card "Kiểm tra & Gộp hồ sơ trùng" ở đầu trang; `dedupCheck.maxScore >= 75` → cảnh báo; 3 lựa chọn `MERGE` / `NEED_EXPLAIN` / `KEEP_DISTINCT`; chỉ gộp khi `sourceId` ở `CHO_DUYET` hoặc `DRAFT`; Hard Block khi cả hai đã gắn EEU khác nhau → `unlink-user`.
2. **Đối chiếu điểm neo ANC-2/3/4** (`NOP-AMEND-002` v3.1.4): Guest không được tìm DB (INV-NOP-07); Admin đối chiếu song song hai cột và chọn 1 trong 3: `CONFIRMED_ANCHOR`, `NEEDS_REVISION`, `DOWNGRADE_TO_ANC0`.
3. **NEEDS_REVISION** (`NOP-AMEND-003` v3.1.6): `revision_deadline_at = now() + 72h`; quá hạn → `SOFT_REJECTED` bằng lazy check; `revision_history[]`; Guest phải giải trình 1-1; Admin được thông báo khi Guest nộp lại.

### 2.5. Kết quả APPROVE của NOP (NOP-DA-001 Mục 2)

Transaction nguyên tử khi APPROVE:
- Ghi `members`: `status='DU_BI'` cho ANC-0/2/3/4, hoặc giữ `'CHINH_THUC'` cho ANC-1/CLAN_SETUP.
- Upsert `addresses` 3 cấp.
- Chốt `user_member_links.approved_ep_member_id`: `DA_DUYET` cho ANC-1/CLAN_SETUP; `DRAFT` (Sandbox) cho ANC-0/2/3/4.
- Lưu gói `MFO_BOOTSTRAP_SEED` chứa `prefilled_family_spf` (applicant, father, mother, grandfather, grandmother, spouses[]) để MFO dựng cụm 5 đời.

Trạng thái sau APPROVE theo từng ANC: xem [03](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md) Mục 2.

## 3. Pha B — Cửa hứng NOP → MFO

Theo handoff V1.2 Mục 4–6 (chi tiết ở [03](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md) và [04](./04-GOVERNANCE-INVARIANTS.md)):

1. Đọc giá trị điểm neo theo thứ tự ưu tiên (Mục 6.5):
   ```js
   const raw = seed?.anchor_level
     ?? seed?.anchor_spec?.anchor_level
     ?? seed?.anchor_type
     ?? spaf?.anchor_level
     ?? spaf?.anchor_spec?.anchor_level
     ?? spaf?.anchor_type;
   ```
2. Chuẩn hóa và map alias về mã ANC chuẩn.
3. Fail-Closed: `null`, rỗng hoặc ngoài tập `{ANC-0, ANC-1, ANC-2, ANC-3, ANC-4, ANC-ROOT}` → `INVALID_NOP_ANCHOR_LEVEL`; không fallback âm thầm sang `UNANCHORED_5L` hoặc `ANCHORED`.
4. Idempotency theo `correlation_id` hoặc `op_case_id`: đã có seed/plan cho cùng định danh → trả kết quả hiện có.
5. ANC-0 thiếu `granted_generation` → `GRANTED_GENERATION_REQUIRED`; không mặc định `null` hay `1`.
6. Ghi seed chuẩn + `mfo_flow_id` bền vững; audit `anchor_level`/`anchor_type` gốc, `mfo_flow_id`, `correlation_id`.

Điểm gắn cửa hứng (Mục 9 bước 2): "tại điểm nhận seed từ NOP (entry của seed hoặc Gate 1)".

## 4. Pha C — MFO 5L Pipeline và Dual-gate

### 4.1. Adaptive Two-Gate (BPMN 1.7 Mục 1.2; Unified 5L V3.2 INV-04)

- Trên cùng một giao diện 5L, mỗi nút có lớp khung quan hệ (`PLAN`) và lớp hồ sơ chi tiết (`RESULT`).
- Cách 1: dựng khung → trình Cửa 1 → sau khi duyệt khung mới điền chi tiết → trình Cửa 2.
- Cách 2 (Adaptive): nhập đủ ngay từ đầu; Cửa 1 duyệt xong thì phiếu tự chuyển sang hàng đợi Cửa 2.
- Cửa 1 chỉ duyệt khung ý đồ; Cửa 2 kiểm tra 100% nút đủ chi tiết trước khi ghi sổ.

### 4.2. Máy trạng thái lô 5L (BPMN 1.7 Mục 5)

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> SUBMITTED_PLAN: Trình Cửa 1
    SUBMITTED_PLAN --> NEEDS_REVISION_PLAN: Cửa 1 trả về
    NEEDS_REVISION_PLAN --> SUBMITTED_PLAN: EU sửa và trình lại
    SUBMITTED_PLAN --> CANCELLED: Rút yêu cầu / Cửa 1 từ chối / Grant hết hạn
    SUBMITTED_PLAN --> PLAN_APPROVED: Cửa 1 duyệt, chưa đủ chi tiết
    SUBMITTED_PLAN --> SUBMITTED_RESULT: Cửa 1 duyệt, đã đủ 100% chi tiết (Adaptive)
    PLAN_APPROVED --> SUBMITTED_RESULT: EU điền đủ và trình Cửa 2
    SUBMITTED_RESULT --> NEEDS_REVISION_RESULT: Cửa 2 trả về
    NEEDS_REVISION_RESULT --> SUBMITTED_RESULT: EU sửa và trình lại
    SUBMITTED_RESULT --> APPROVED: Cửa 2 ghi Cây Chính
    SUBMITTED_RESULT --> REJECTED: Cửa 2 từ chối
    APPROVED --> [*]
```

> `MFO-DOCTRINE-3.0-20261013` quy định một bộ trạng thái khác (6 trạng thái + 3 cờ). Xem Gap G-12.

### 4.3. Hành vi Cửa 2 theo flow đã kích hoạt (handoff V1.2 Mục 5, 6.2)

| `mfo_flow_id` | Hành vi chính sau Cửa 2 |
| :--- | :--- |
| `UNANCHORED_5L` | Tạo cụm độc lập, root không cha/mẹ, generation theo `granted_generation`, không bắt neo. Nhánh `UNANCHORED` + `mfo_flow_id === 'UNANCHORED_5L'`: **không** bắt `resolvedAnchorMemberId`. Root Line 0: `father_id`/`mother_id` = null, `generation` = `granted_generation`, `status` = `CHINH_THUC` |
| `SELF_CLAIM` | Gắn vào member có sẵn (SAME_PERSON), không tạo member mới thừa |
| `SPOUSE_ANCHOR` | Tạo / gợi ý marriage với điểm neo |
| `PARENT_ANCHOR` | Gắn parentage dưới điểm neo (AS_CHILD_OF_ANCHOR) |
| `ANCESTOR_BRIDGE` | Dùng SPF cha/mẹ làm nút cầu nối trung gian |
| `CLAN_SETUP` | Khởi tạo dòng họ mới, auto-pass Gate 1 nếu đủ điều kiện |

Gate 2 đọc lại `mfo_flow_id` đã lưu, không suy diễn lại.

### 4.4. Ghi sổ Cửa 2 (E2E IMPL V2.3 Mục 3.3; FTDI 1.0.5 Mục 6.3)

Trong một `prisma.$transaction` có `SELECT pg_advisory_xact_lock(hashtext('topology:' || tenantId))`:
1. Kiểm tra `Maker != Checker`: nếu `submitterUserId === approverUserId`, đếm người giữ quyền Cửa 2 (`TRUONG_HO`, `TRUONG_TOC`); count > 1 → `HTTP 403 MAKER_CHECKER_VIOLATION`; count === 1 → yêu cầu `review_note.length >= 10` và ghi `self_approved: true` vào `business_process_logs`.
2. Tạo `members` mới với `created_by_member_id = submitter.member_id` (ESAP bổ sung: bắt buộc ghi `created_by_member_id` trong `approveResult`).
3. Tạo `marriages` (theo `spouse_order`).
4. Tạo `citations` (`locator = 'MFO_TICKET::' + ticketId`), ghi `parentages` + `evidence_links`, áp dụng Source Tier.
5. Nếu nguồn từ `provisional_trees`: cập nhật `materialized_member_id`, `merged_at`, đặt `status = MERGED`, tăng `used_count` trên grant, chạy `recomputeGenerations`.

## 5. Pha D — Cụm dự bị / cụm nổi và gắn vào Cây Chính

Tài liệu nguồn mô tả **nhiều mô hình lưu cụm chưa neo khác nhau**:

| Mô hình | Cách lưu | Điều kiện lên Cửa 2 | Nguồn |
| :--- | :--- | :--- | :--- |
| Cây nhỏ (Path B) | `small_trees`, trạng thái `CHO_GHEP` → `MERGE_SMALL_TREE` | Admin ghép | `AMEND-MFO-2026-01-CANVAS-LINK-EXISTING-5.4` |
| Single 5L | `proposals` (`ticket_type = 'MFO_5L_LOT'`), `lot_mode = 'UNANCHORED'`; `small_trees` DEPRECATED | Cửa 2 chốt `resolvedAnchorMemberId` + `anchorRelationType` | Unified 5L V3.2 |
| Provisional branch | `branches.status = PROVISIONAL` | Admin ghép mắt xích → `MERGED` | FTDI 1.0.5 Mục 5; RBAC V1.3 Mục 6.2 |
| Kho Cụm Dự bị | `provisional_trees` + `provisional_tree_nodes` | `resolved_anchor_member_id != NULL` → `READY_FOR_GATE2` | E2E SPEC V2.3 |
| Cụm nổi ANC-0 | Sau Gate 2 là cụm nổi hợp lệ, root `CHINH_THUC` | Không cần neo ở Gate 2; gắn sau thủ công bởi CLAN_ADMIN | handoff V1.2 Mục 6.2, 7, 10 |

Vòng đời `provisional_trees` (E2E SPEC V2.3): `DRAFT` → `SUBMITTED_GATE1` → `VERIFIED_CLUSTER` → `READY_FOR_GATE2` → `MERGED`; `REJECTED`.

Đường neo sau cho cụm nổi ANC-0 (handoff V1.2 Mục 10): "Việc gắn vào cây chính sau này được thực hiện thủ công bởi CLAN_ADMIN, tái sử dụng các flow neo hiện có (ANC-3 / ANC-4) hoặc amendment riêng nếu cần. Cụm không bị cô lập vĩnh viễn."

Sự không thống nhất giữa các mô hình được ghi ở Gap G-04, G-05.

## 6. Luồng theo từng cấp điểm neo (tóm tắt)

| ANC | Sau NOP APPROVE | Flow MFO | Kết quả cuối |
| :--- | :--- | :--- | :--- |
| ANC-0 | link `DRAFT` (Sandbox), `approved_ep_member_id = null`; `members` `DU_BI` | `UNANCHORED_5L` | Cụm độc lập tối đa 5 đời; sau Cửa 2 là cụm nổi; CLAN_ADMIN gắn sau |
| ANC-1 | link `DA_DUYET`, `approved_ep_member_id = target_member_id` | `SELF_CLAIM` | Vào thẳng cây chính thức; `PROFILE_CORRECTION` nếu có Diff cấu trúc |
| ANC-2 | link `DRAFT`, `approved_ep_member_id = spouse_member_id` | `SPOUSE_ANCHOR` | Nối hôn nhân với điểm neo |
| ANC-3 | link `DRAFT`, `approved_ep_member_id = parent_member_id` | `PARENT_ANCHOR` | Nối huyết thống dưới điểm neo |
| ANC-4 | link `DRAFT`, `approved_ep_member_id = ancestor_member_id` | `ANCESTOR_BRIDGE` | SPF cha/mẹ làm nút cầu nối |
| ANC-ROOT | Tạo tenant mới, CLAN_ADMIN + `DA_DUYET` (UAT-07) | `CLAN_SETUP` | Khởi tạo dòng họ mới |

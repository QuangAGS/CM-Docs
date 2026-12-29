# 04 — Bất biến quản trị: Dual-gate, Fail-Closed, Idempotency, Persistence

[← 03](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [05 →](./05-FROZEN-AMENDMENTS-REGISTRY.md)

## 1. Dual-gate (Cửa 1 & Cửa 2)

| Quy tắc | Nội dung | Nguồn |
| :--- | :--- | :--- |
| Cửa 1 | Elder / Trưởng chi (`BRANCH_HEAD`) thẩm định **khung ý đồ** 5 đời và đề xuất điểm neo; không bắt buộc duyệt chi tiết cá nhân | BPMN 1.7 Mục 0.2 |
| Cửa 2 | `CLAN_ADMIN` kiểm tra 100% nút đủ chi tiết, rà soát Member Reuse Alert, chốt điểm neo, ghi sổ | BPMN 1.7 Mục 0.2, 6 |
| Adaptive | Cửa 1 duyệt xong, nếu đủ 100% chi tiết → tự chuyển `SUBMITTED_RESULT` | Unified 5L V3.2 INV-04 |
| Cửa hứng không thay thế Gate 1/2 | "Cửa hứng không thay thế Gate 1 / Gate 2"; "Không thay đổi dual-gate, Maker≠Checker, dual-write parentages, audit" | handoff V1.2 Mục 3, 7 |
| Maker ≠ Checker | Vẫn áp dụng sau cửa hứng. Ngoại lệ một người giữ quyền Cửa 2: `review_note.length >= 10`, log `self_approved: true` | handoff V1.2 Mục 7; E2E IMPL V2.3 Mục 3.3 |
| Bypass Gate 1 | Trưởng chi nộp `ANCHORED_SUBTREE` đi thẳng Cửa 2 | E2E IMPL V2.3 QA-E2E-05 |
| Auto-pass Gate 1 | ANC-ROOT / CLAN_SETUP "auto-pass Gate 1 nếu đủ điều kiện" | handoff V1.2 Mục 5 |
| Clan-Setup qua 2 cửa | `NEW_CLAN_SETUP`: "Qua 2 cửa (Cửa 1 chốt khung → Cửa 2 chốt hồ sơ & ghi thẳng Cây Chính)" | BPMN 1.7 Mục 2 |
| Dual-write parentages | "chỉ xảy ra khi có quan hệ cha-con thực sự" | handoff V1.2 Mục 7 |

Mâu thuẫn về Gate 1 của CLAN_SETUP: xem Gap G-11.

## 2. Fail-Closed

### 2.1. Tại cửa hứng (handoff V1.2 Mục 6.5)

- Nhận cả mã ANC chuẩn lẫn alias.
- Đọc theo thứ tự `seed.anchor_level ?? seed.anchor_spec?.anchor_level ?? seed.anchor_type ?? spaf.anchor_level ?? spaf.anchor_spec?.anchor_level ?? spaf.anchor_type`.
- Sau chuẩn hóa, nếu `null`, rỗng hoặc ngoài `{ANC-0, ANC-1, ANC-2, ANC-3, ANC-4, ANC-ROOT}` → từ chối, `INVALID_NOP_ANCHOR_LEVEL`, không tạo seed (AC-8).
- "Tuyệt đối không fallback âm thầm sang `UNANCHORED_5L` hoặc `ANCHORED`."
- ANC-0 thiếu `granted_generation` → `GRANTED_GENERATION_REQUIRED`.
- "Fail-Closed: dữ liệu không hợp lệ không được phép vào MFO." (Mục 7)

> Ghi chú nội bộ nguồn: chú thích trong Mục 6.1 chỉ liệt kê `anchor_level ?? anchor_spec?.anchor_level ?? anchor_type`, còn Mục 6.5 và AC-11 dùng thứ tự 6 nguồn. Xem Gap G-16.

### 2.2. Trong MFO và FTDI

| Quy tắc | Mã lỗi / hành vi | Nguồn |
| :--- | :--- | :--- |
| Cycle Detection Fail-Closed | `ACYCLIC_CONFIRMED` mới được commit; `CYCLE_DETECTED` / `VALIDATION_INCOMPLETE` chặn | FTDI 1.0.5 Mục 9.1; CANVAS-LINK 5.4 Mục 50.3 |
| Early DFS Cycle Check tại Cửa 1 | `409 CYCLE_DETECTED_EARLY` | Unified 5L V3.2 INV-06 |
| Cửa 2 thiếu thông tin nút | `422 INCOMPLETE_SKELETON_NODES` | INV-05 |
| Override điểm neo không giải trình | `400 ANCHOR_OVERRIDE_REASON_REQUIRED` (< 15 ký tự) | INV-07 |
| Gối đầu trước khi gắn neo | `400 UNANCHORED_CHAINING_FORBIDDEN` | INV-01 |
| Thiếu grant / vượt quota | `403 UNANCHORED_GRANT_REQUIRED`, `409 UNANCHORED_QUOTA_EXCEEDED` | INV-02 |
| Proxy với lô UNANCHORED | `400 UNANCHORED_PROXY_FORBIDDEN` | INV-03 |
| Gợi ý chéo cụm không hợp lệ | `400 INVALID_CROSS_CLUSTER_HINT`, `CIRCULAR_CLUSTER_HINT` | E2E SPEC V2.3 Mục 5.1 |
| Turnstile | Fail-Closed | NOP-AMEND-001 v3.1.3 Tầng 2 |

### 2.3. Trong NOP

| Quy tắc | Hành vi | Nguồn |
| :--- | :--- | :--- |
| Single Active Case (INV-NOP-06) | `HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED` kèm `active_case_id` | BPA-001; DA-001 |
| Bot gửi register thiếu Turnstile / điền `hp_field` | HTTP 400/403, không ghi `users` / `onboarding_cases` | AMEND-001 AC-AMEND-04 |
| Zero Guest DB Enumeration (INV-NOP-07) | Guest không được truy vấn `members` để tìm điểm neo | AMEND-002 |
| Optimistic lock | `409 DRAFT_VERSION_CONFLICT` + `force_overwrite` | DA-001 |
| NEEDS_REVISION / PENDING_APPROVAL | 423, không tăng login attempt lock; 403 `PERMANENT_REJECTED` | DA-001 |

## 3. Tenant isolation (S0.1)

| Quy tắc | Nội dung | Nguồn |
| :--- | :--- | :--- |
| Tenant Context | Ngữ cảnh kỹ thuật giữ suốt request: `tenantId`, `actorId`, `actorType`, `correlationId`; tenant lấy từ Tenant Context, client không quyết định `tenant_id` | `EGAL-25 Prisma Usage Doctrine` IV |
| S0.1 | "STRICT thiếu ALS + không `allowUnscoped` → throw S0.1"; không inject `tenant_id` vào `update` / `findUnique` / `delete`; inject `findMany` / `findFirst` / `updateMany` / `deleteMany` | `HandOver-Post-OP-A01-2026-08-28` Mục 2 |
| SYS | SYS JWT: `tenantId: null`, `allowUnscoped: true`; cross-tenant qua `sysAccess` hoặc `runWithTenantContext({ tenantId đích, allowUnscoped })` | cùng nguồn |
| Multi-Home | Chuyển `activeTenantId` mà không rò dữ liệu (fail-closed); bảng danh tính `users`, `tenants`, `user_member_links` không bị lọc nhầm; job nền không mất ALS | `AMEND-RP-OP-2026-02 — Multi-Home Context Isolation` (Draft) |

Các đặc tả NOP, MFO và handoff **không** nhắc S0.1 hay Tenant Context. Đây là ràng buộc nền tảng áp dụng cho mọi API NOP/MFO, cần kiểm tra ở Bước 2 (Gap G-21).

### 3.2. Kiến trúc Multi-Home (Đa dòng họ) & Cô lập ngữ cảnh

**Multi-Home** cho phép một tài khoản người dùng (`users`) thuộc **nhiều dòng họ (`tenants`)** cùng lúc và chuyển đổi ngữ cảnh làm việc tức thì mà không làm hỏng Prisma Client singleton và không rò dữ liệu chéo dòng họ (nguồn: `AMEND-RP-OP-2026-02 — Multi-Home Context Isolation` V1.2, `ARCH-SPEC-RBAC-REBAC-2026-V1.3`, `NOP-DA-001`, `NOP-IP-001`).

1. **Mô hình dữ liệu & phân làn SSOT:**
   ```text
   users (1) ── (*) user_member_links (*) ── (1) tenants
                        └── member_id → members (trong đúng tenant)
   ```
   - `users` chỉ làm **AuthN toàn cục** (truy vấn qua `basePrisma.users`, thuộc `GLOBAL_MODELS`, không inject `tenant_id`).
   - `user_member_links` là **AuthZ SSOT** theo cặp `(user_id, tenant_id)`: quyết định `member_id`, `role_in_tenant`, `link_type`, `status` (`DA_DUYET` / `DRAFT`), `approved_ep_member_id`, `is_default`.
   - **Cấm** dùng `users.tenant_id` hoặc `users.member_id` làm ngữ cảnh dòng họ đang làm việc (đó chỉ là home mặc định legacy; dùng nhầm gây lỗi 401 trên `/api/auth/me` và `/api/me/profile` khi chuyển sang dòng họ phụ).

2. **Snapshot JWT & Chuyển ngữ cảnh (`switch-context`):**
   - JWT mang snapshot phiên hiện hành: `userId`, `activeTenantId`, `activeMemberId`, `roleInTenant`, `linkType`, `activeLinkStatus`.
   - Khi đổi dòng họ: `POST /api/auth/switch-context { targetTenantId }` → kiểm tra `user_member_links` trạng thái `DA_DUYET` bằng `basePrisma` → ký JWT mới.
   - **Ràng buộc TTL:** JWT mới phải kế thừa `exp` của token gốc (hoặc trần 8h–12h), **không** reset `expiresIn: 24h` mỗi lần switch để tránh gia hạn phiên vô hạn.
   - **Frontend:** Đổi vai trò cùng tenant dùng `navigate(path)`; đổi sang tenant khác dùng `switchContext(tenantId, path)` rồi `window.location.href = path` (cấm gọi `reload()` rồi `navigate()`).

3. **Quan hệ với Tenant Isolation (S0.1), ALS & Heavy-Write Guard:**
   - Mọi request đi qua `verifyToken` phải gắn ALS (`tenantContext.run` / `tenantStorage.run`) từ `activeTenantId` trong JWT; worker/job nền phải mang theo `activeTenantId` + `actorId` và chạy trong `runWithTenantContext`.
   - Prisma Extension giữ nguyên quy tắc Fail-Closed (S0.1): không inject `tenant_id` vào `GLOBAL_MODELS` (`users`, `tenants`, `user_member_links`); `findUnique` lệch tenant trả `null` (404, cấm 403 tránh ID enumeration); mutate theo id dùng `updateMany`/`deleteMany({ id, tenant_id })` + đọc lại bản ghi; transaction nghiệp vụ đi qua `prisma.$transaction` / `withTransaction`, không đi qua `basePrisma.$transaction`.
   - **Heavy-Write Guard:** Mọi thao tác ghi nặng (duyệt NOP, sửa/duyệt phả đồ MFO, quỹ, đổi role) bắt buộc tái kiểm `user_member_links` đang `DA_DUYET` ở DB (không chỉ tin JWT claims cũ sau khi quyền đã bị thu hồi).

4. **Quan hệ với NOP và MFO:**
   - **Trong NOP:** Hỗ trợ trực tiếp qua ngữ cảnh **`CTX-04 (MULTI_HOME_JOIN)`** — thành viên đã đăng nhập (EEU, nhánh `a` từ `HeaderSwitcher`) xin gia nhập thêm dòng họ khác, được miễn xác thực lại ở PR3-Gate và kiểm thử ở `UAT-06` (`NOP-DA-001`, `NOP-UXD-001`, `NOP-IP-001`). Khi Admin dòng họ đích `APPROVE`, hệ thống tạo/cập nhật bản ghi `user_member_links` tương ứng cho dòng họ đó (không ghi đè liên kết của các dòng họ cũ).
   - **Trong MFO:** Mọi thao tác MFO (Cửa 1, Cửa 2, `provisional_trees`, `AuthorityScopeService`) chạy hoàn toàn trong ngữ cảnh `activeTenantId` của phiên hiện tại và tra quyền từ `user_member_links(user_id, activeTenantId)` + `member_offices`.
   - **Điểm cần chốt ở Bước 2 (Gap G-27):** `BFA-MFO-Doctrine-v1.3.0` trước đây ghi *"Multi-home = không làm"*, trong khi NOP đã chuẩn hóa `CTX-04 MULTI_HOME_JOIN` và `AMEND-RP-OP-2026-02` đã định nghĩa cơ chế cô lập Multi-Home (trạng thái Draft chờ đóng băng). Bước 2 cần xác nhận code BE/FE của MFO và NOP Handoff đều đọc `activeTenantId` / `activeMemberId` từ JWT + `user_member_links`, không rơi về `users.tenant_id`.

## 4. Mã lỗi SSOT liên quan NOMP

| Mã lỗi | HTTP (nếu nguồn nêu) | Ý nghĩa | Nguồn |
| :--- | :--- | :--- | :--- |
| `INVALID_NOP_ANCHOR_LEVEL` | — | Điểm neo NOP không hợp lệ tại cửa hứng | handoff V1.2 |
| `GRANTED_GENERATION_REQUIRED` | — | ANC-0 thiếu `granted_generation` | handoff V1.2 |
| `ACTIVE_CASE_LIMIT_EXCEEDED` | 429 | Đã có 1 hồ sơ NOP chưa duyệt | BPA-001; DA-001 |
| `ACCOUNT_NEEDS_REVISION` | 423 | Hồ sơ cần bổ sung | UXD-001 |
| `DRAFT_VERSION_CONFLICT` | 409 | Xung đột phiên bản nháp | DA-001 |
| `INVALID_CREDENTIALS` | 401 | Sai thông tin đăng nhập | UXD-001 |
| `UNMERGE_WINDOW_EXPIRED`, `UNMERGE_BLOCKED_MODIFIED_AFTER_MERGE` | 409 | Chặn hoàn tác gộp | DEDUP v1.5 |
| `CANNOT_UNLINK_SOLE_ADMIN`, `NO_USER_LINKED`, `REASON_TOO_SHORT`, `MEMBER_NOT_FOUND`, `UNAUTHORIZED` | 400 / 404 / 403 | `unlink-user` | DEDUP v1.5 |
| `UNANCHORED_CHAINING_FORBIDDEN` | 400 | INV-01 | Unified 5L V3.2 |
| `UNANCHORED_GRANT_REQUIRED` / `UNANCHORED_QUOTA_EXCEEDED` | 403 / 409 | INV-02 | Unified 5L V3.2 |
| `UNANCHORED_PROXY_FORBIDDEN` | 400 | INV-03 | Unified 5L V3.2 |
| `INCOMPLETE_SKELETON_NODES` | 422 | INV-05 | Unified 5L V3.2 |
| `CYCLE_DETECTED_EARLY` | 409 | INV-06 | Unified 5L V3.2 |
| `ANCHOR_OVERRIDE_REASON_REQUIRED` | 400 | INV-07 | Unified 5L V3.2 |
| `MAKER_CHECKER_VIOLATION` | 403 | Người nộp tự duyệt khi có nhiều người giữ quyền Cửa 2 | E2E IMPL V2.3 |
| `INVALID_CROSS_CLUSTER_HINT` / `CIRCULAR_CLUSTER_HINT` | 400 / — | Anti-circular hint | E2E SPEC V2.3 |
| `CONCURRENT_TRANSACTION_LOCKED` | 409 | Lock timeout `55P03` | RP-OP baseline ARCH-04 |
| `MFO_HOLD_CONFLICT`, `MFO_SMP_INCOMPLETE`, `MFO_GATE2_CLOSED`, … | — | Mã lỗi MFO hai cửa | `MFO-DOCTRINE-3.0` Mục 8 |
| S0.1 | — | Tenant context missing | Post-OP A01 handover |

Nguyên tắc CED v1.1.0: mã lỗi ổn định, `correlationId` bắt buộc tại Global Handler. NOP-UXD-001: không hiển thị mã HTTP kỹ thuật thô cho người dùng; cấm Toast tự tắt.

## 5. Idempotency

| Điểm | Quy tắc | Nguồn |
| :--- | :--- | :--- |
| Cửa hứng | Chống kích hoạt trùng theo `correlation_id` hoặc `op_case_id`; đã có seed/plan cho cùng định danh → trả kết quả hiện có, không tạo mới (AC-9) | handoff V1.2 Mục 6.7 |
| RP/OP | "Gọi nhiều lần với cùng tham số chỉ sinh ra side-effect đúng một lần"; `decideReferral` lần 2 trả 200 | RP-OP baseline |
| `rap_seed` | Chỉ tiêu thụ một lần cho lô MFO đầu tiên (`consumed_by_proposal_id`) | E2E SPEC V2.1 Mục 4.3 |
| Migration `small_trees` | One-time idempotent migration | Unified 5L V3.2 Mục 2.3 |

Tên `op_case_id` là khóa của tiến trình OP cũ; handoff không nói rõ trường tương ứng của hồ sơ NOP (`onboarding_cases.id`?). Xem Gap G-19.

## 6. Persistence

| Dữ liệu | Nơi lưu / quy tắc | Nguồn |
| :--- | :--- | :--- |
| Hồ sơ NOP | SPAF v2.0-NOP trong `onboarding_cases`; không sinh `DU_BI` trước APPROVE (INV-NOP-03) | BPA-001 |
| `MFO_BOOTSTRAP_SEED` | Xuất khi APPROVE, chứa `prefilled_family_spf` | DA-001 |
| `mfo_flow_id` | Lưu bền vững trong seed payload (hoặc `meta` / `seed_payload`) tại thời điểm handoff; Gate 2 (có thể bất đồng bộ) đọc lại, không suy diễn lại | handoff V1.2 Mục 6.6 |
| `granted_generation` | Ghi lúc duyệt khung | `BFA-MFO-Doctrine-v1.2.0`; handoff 6.8 |
| `smp_staging_data` | Staging Cửa 2 trong `proposals.payload` | AMENDMENT4 |
| ESAP | Prefill Cửa 2 từ `onboarding_cases.metadata.spaf` qua `getSeedContext()` (Zero Re-entry); `addresses`/`contact` để sau Cửa 2 | AMEND-MFO-2026-04 |
| `revision_history[]` | `onboarding_cases.metadata` | AMEND-003 |
| Cụm dự bị sau MERGED | Giữ nguyên `provisional_tree_nodes` để audit, ghi `materialized_member_id`, `merged_at` | E2E SPEC V2.3 |
| `members.created_by_member_id` | Bất biến lịch sử; căn cứ quyền bổ sung hồ sơ sau Cửa 2 | RBAC V1.3; AMEND-MFO-2026-04 |

## 7. Business Ledger, Communication Ledger & SRPF

Tên viết tắt dùng trong mục này (đường dẫn đầy đủ tại [README Mục 4.3](./README.md#4-bảng-truy-vết-nguồn-source-traceability)):

| Viết tắt | Tài liệu nguồn |
| :--- | :--- |
| Prisma Doctrine | `Doctrines docs/Ledgers/EGAL-25 Prisma Usage Doctrine.md` |
| Comm ADR | `Doctrines docs/Ledgers/3-Jun-2026 01_EGAL_25.x_Communication_Architecture_EN.md` |
| Pivot | `Doctrines docs/Ledgers/7-Jun-2026 05_EGAL_25.x -Architecture Pivot .md` |
| Phase 6B | `Doctrines docs/Ledgers/7-Jun-2026 EGAL-25.x - Phase 6B.md` |
| Onboarding Doctrine | `Doctrines docs/Onboarding/24-jun-2026 EGAL-25.x Onboarding Process Doctrine.md` (tiến trình onboarding cũ, gồm phần tóm lược và phần `DETAIL RECOMMENDATIONS`) |
| RP/OP baseline | `Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-03-BASELINE.md` |
| C6 | `Doctrines docs/Onboarding/HandOff-C6-OP-SRPF-Move-Correlation v1.0.0-FINAL.md` |
| Post-OP 2.2.2 | `Doctrines docs/POST OP/BFA-Post-OP-myClan-v2.2.2-Amendment.md` (DRAFT-2) |
| BL Handover | `BFA/MFO/HandOver-BFA-222-B3-A01-BL-2026-09-01.md` |
| VOL I-02 / VOL II-06 / VOL II-07 | Các tài liệu Serie B V2.1 trong `Architecture docs/SERIE-B/` |
| SRPF | `Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` |

### 7.1. Business Ledger Doctrine (Business Process Ledger & Audit Ledger)

**Định nghĩa.** Theo VOL I-02 Mục 6.1 (nguyên tắc 7 — Business Ledger Doctrine), mọi hoạt động có ý nghĩa lịch sử hoặc làm thay đổi trạng thái thực thể nghiệp vụ đều phải tạo một mẩu tin sổ cái bất biến, không thể sửa đổi hoặc xóa bỏ thô. VOL II-06 Mục 3.1 chia miền này thành 4 sổ logic: **Financial Ledger**, **Governance Ledger** (lịch sử thay đổi tộc ước, kết nạp, trục xuất thành viên), **Ritual Ledger** và **Audit Ledger**. Các sổ này tách biệt với **Communication Ledger** ở Mục 7.2. Ở tầng triển khai EGAL-25, các lớp dữ liệu được phân biệt như sau:

| Lớp | Lưu ở đâu | Câu hỏi / vai trò | Nguồn |
| :--- | :--- | :--- | :--- |
| Trạng thái nghiệp vụ (Domain State) | `onboarding_cases` (Business Case Aggregate Root), `users`, `members`, `branches`, `proposals` | Hồ sơ, tài khoản, thành viên, lô đang ở trạng thái nào hiện tại | Onboarding Doctrine Mục I–III, XI; Prisma Doctrine Mục XIV |
| **Business Process Ledger (BPL / BL)** | `business_process_logs` | Hệ thống đã thực hiện Business Process nào, ai thực hiện, kết quả ra sao, retry bao nhiêu lần, dữ liệu nghiệp vụ nào liên quan. Dùng làm timeline nghiệp vụ | Prisma Doctrine Mục 7.1, 8.2; SRPF Mục 2 |
| **Audit Ledger** | `audit_logs` | Dữ liệu nào đã thay đổi, trước/sau là gì, ai thay đổi, vì lý do gì (`table_name`, `record_id`, `action`, `old_data`, `new_data`, `changed_by`, `change_reason`). Dùng cho audit/forensic | Prisma Doctrine Mục 8.1–8.2 |
| **Communication Ledger (CL)** | `notifications`, `notification_recipients`, `notification_deliveries` | Lịch sử truyền thông: sự kiện thông báo, người nhận, kết quả gửi theo kênh | Prisma Doctrine Mục 9.1; Onboarding Doctrine Mục XI |
| Projection | Sơ đồ cây, bản in của Family Tree; `LedgerProjection`, `FundBalanceView` của VOL II-06 | Chỉ trình bày, không thay đổi dữ liệu gốc; số dư hiển thị có thể tính lại bằng replay chuỗi lịch sử | TFD-001 P-07; VOL II-06 Mục 3.3, 6.3, ADR-03 |

`business_process_logs` không thay thế audit log và không thay thế notification (Prisma Doctrine Mục 7.1). Một Business Process có thể tạo nhiều Audit Log cho nhiều bảng (Mục 8.2). Mỗi bảng giữ trạng thái riêng — ví dụ `onboarding_cases.status`, `members.status`, `business_process_logs.process_status`, `notifications.status`, `notification_deliveries.status` — và các trạng thái này không mâu thuẫn nhau (Mục XIV).

**Nguyên tắc cốt lõi:**

| Nguyên tắc | Nội dung theo nguồn | Nguồn |
| :--- | :--- | :--- |
| Phạm vi bắt buộc ghi | Bắt buộc ghi BPL cho User lifecycle (kể cả `USER_APPROVAL`, `USER_REJECTION`), Security, Membership, Onboarding (`ONBOARDING_CASE_CREATE`, `ONBOARDING_SUBMIT`, `ONBOARDING_APPROVE`), Clan, Financial, Tree operation (`BRANCH_MERGE`, `MEMBER_REPARENT`), Administrative | Prisma Doctrine Mục 7.2 |
| Nguyên tử trong transaction | "Các thay đổi nghiệp vụ chính thức và Business Process Ledger phải nằm trong cùng transaction." Rollback thì cả dữ liệu lẫn business log đều không được ghi sai. Mẫu chuẩn ghi cả `business_process_logs`, `audit_logs` và `notifications` trong cùng `tx`. Ghi BL thất bại → fail command, cấm nuốt lỗi | Prisma Doctrine Mục 6.1, 6.2, 11.2; Onboarding Doctrine, phần chi tiết Mục XII; BL Handover Mục 2–3; Post-OP 2.2.2 Mục 5 |
| Bất biến / append-only | Không xóa vật lý `business_process_logs`, `audit_logs`, `notifications`, `notification_deliveries` trong vận hành bình thường. Sửa sai bằng cách thêm bản ghi mới (Correction Entry; ở DEDUP là bản ghi `UNMERGE`). BPL của MFO là append-only; cấm sửa `audit_logs` | Prisma Doctrine Mục XIII; VOL II-06 Mục 3.1, ADR-02; `NOP/NOP_Amendment_DEDUP-Final.md` Mục 1.6; `BFA/MFO/MFO Core Lifecycle 2.0.md` Phần 1 Mục VI; `BFA/MFO/BFA-MFO-Doctrine-v1.3.0.md` Mục 7 |
| Correlation ID & retry | `correlation_id` tạo một lần tại entry point của Business Flow, truyền xuyên suốt, không tạo mới giữa service. `correlation_id` là trace key, không phải PK; retry giữ nguyên `correlation_id`, tăng `attempt_no` và phải idempotent. Phạm vi của correlation khác nhau giữa các nguồn — xem Mục 7.3 | Prisma Doctrine Mục V, XII |
| Snapshot / trước–sau | Metadata BPL gồm `context` (`target_id`, `target_name` là snapshot lịch sử, không join realtime để hiển thị lại tên cũ) và `payload` (ví dụ `before_status`, `after_status`). Audit lưu `old_data` / `new_data` | Prisma Doctrine Mục 7.3, 8.1; SRPF Mục 9.3; Onboarding Doctrine Mục XV.4 |
| Chuẩn hóa `process_type` | Phải đồng bộ enum PostgreSQL `business_process_type`, enum Prisma và validator; thiếu schema thì từ chối ghi log | Onboarding Doctrine Mục XV.4; Post-OP 2.2.2 Mục 5 |
| Tenant Context | Tenant Context giữ `tenantId`, `actorId`, `actorType`, `correlationId` để gắn actor, correlation và bảo đảm audit trail, business logs, notifications đúng tenant. Client không quyết định `tenant_id`. Tác vụ không thuộc tenant cụ thể (cron, retry, system notification, system audit) dùng `runWithSystemContext`; không dùng `basePrisma` chỉ vì thiếu tenant. Xem Mục 3 | Prisma Doctrine Mục 3.2, IV, 10 |
| Không ghi dữ liệu nhạy cảm | Cấm ghi password, password hash, OTP, reset/access/refresh token, full identity document, raw request headers, full authentication payload vào metadata | Prisma Doctrine Mục 7.4 |
| **Zero Ledger Pollution** | Trong nguồn, "Ledger (Sổ cái)" ở đây là **các bảng dữ liệu cốt lõi** (`members`, `user_member_links`, `parentages`…). Cấm insert dữ liệu chưa kiểm duyệt vào `members`, `branches`, `parentages`, `marriages`, `tenants`, `clan_profiles`, `user_member_links`, `profile_edit_grants` trước khi case `APPROVED`. Danh sách được phép ghi trước duyệt gồm `onboarding_cases`, `media` (loại `ONBOARDING_CASE`), **`business_process_logs` và Communication Ledger**. Tương ứng NOP: không sinh `DU_BI` trước APPROVE (INV-NOP-03) | RP/OP baseline Mục 0.0, 1 [ARCH-01]; `NOP/NOP-BPA-001_Business_Process_Architecture_v3.1_FINAL_FROZEN.md` Mục 1 |

**Dữ liệu nào không làm tăng sổ cái:** Bot gửi register thiếu Turnstile hoặc điền `hp_field` bị từ chối ngay, không phát sinh bản ghi `users` / `onboarding_cases` (`NOP/NOP-AMEND-001_v3.1.3_Deferred_Verification_and_Single_SPAF.md` AC-AMEND-04). Gọi lặp idempotent như `decideReferral` lần 2 trả HTTP 200 và không ghi log (RP/OP baseline Mục 5 [NFR-01]). Thao tác đọc `GET` / search không ghi BL, CL (Post-OP 2.2.2 Mục 7.2; BL Handover Mục 2). MFO `SAVE_DRAFT` không sinh correlation, nhưng `audit_logs` hành động `CAP_NHAT` vẫn áp dụng cho lưu nháp đè (`BFA/MFO/MFO Core Lifecycle 2.0.md` Phần 1 Mục VI, Phần 2). Ngược lại, **quyết định từ chối, trả lại hoặc hủy hồ sơ là hành động nghiệp vụ và vẫn phải lưu vết**: Prisma Doctrine Mục 7.2 liệt kê `USER_REJECTION`; Onboarding Doctrine Mục VII và XV.1 đề xuất `ONBOARDING_REVISION_REQUEST`, `ONBOARDING_REJECT`, `ONBOARDING_CANCEL`, `ONBOARDING_CASE_EXPIRE`; SRPF Mục 6 đưa `RETURN_FOR_REVISION` và `REJECT` vào các Action quan trọng.

### 7.2. Communication Ledger Doctrine

**Định nghĩa.** Communication Ledger là cơ chế ghi nhận và điều phối thông báo gắn với Correlation, hiện ưu tiên dùng Notification Orchestrator (SRPF Mục 2). Theo VOL II-07 Mục 4.1, đây là phân hệ lưu vết vĩnh viễn trạng thái phân phối, biên nhận thông điệp, làm bằng chứng tộc sự không thể tẩy xóa. Comm ADR Mục 14.2 yêu cầu lưu preferences, bindings, notifications, delivery attempts và results thay vì "fire-and-forget messaging".

**Mô hình dữ liệu:**

| Thực thể | Vai trò | Nguồn |
| :--- | :--- | :--- |
| `notifications` | Nội dung / sự kiện truyền thông cấp nghiệp vụ | Prisma Doctrine Mục 9.1; Onboarding Doctrine, phần chi tiết Mục VIII |
| `notification_recipients` | Người nhận; một notification có thể gửi tới nhiều người (ví dụ nhiều Admin) | cùng nguồn; Comm ADR Mục 14.8 |
| `notification_deliveries` | Lịch sử gửi theo từng kênh | Prisma Doctrine Mục 9.1 |
| `user_contact_preferences` | Sở thích kênh; sau Pivot chỉ còn kênh chính thức `EMAIL`, `IN_APP`, `WEB_PUSH` (IN_APP có thể ngầm định) | Pivot Phần VI Mục 7, Phần IX Mục 4 |
| `communication_bindings` | Đầu cuối có thể gửi tới (`EMAIL`, `WEB_PUSH`); IN_APP không cần binding | Pivot Phần VI Mục 8, Phần IX Mục 5 |
| `tenant_social_spaces` | Không gian cộng đồng của dòng họ (Zalo, Telegram, WhatsApp, Facebook); NOP tái sử dụng cho trang `/onboarding/connect` | Pivot Phần IX Mục 8; `NOP/NOP-AMEND-003 v3.1.6-FINAL.md` Mục 4 |

Prisma Doctrine Mục 9.1 nêu rõ "Không cần tạo bảng `communication_events` riêng." Mô hình khái niệm trong Comm ADR Mục 14.4–14.13 gồm 5 entity: `UserCommunicationPreference`, `CommunicationBinding`, `Notification` → `NotificationRecipient` → `NotificationDelivery` (`DeliveryStatus`: `PENDING`, `SENT`, `FAILED`, `MANUAL_REQUIRED`, `READ`; delivery lưu `sentAt`, `deliveredAt`, `readAt`, `retryCount`, `failureReason`). Mô hình này là bản thiết kế 03/06/2026; tên và kiểu trường khác với ví dụ trong Prisma Doctrine (xem bảng khác biệt ở Mục 7.3).

**Nguyên tắc cốt lõi:**

1. **Tách business logic khỏi việc gửi tin.** Business module chỉ phát sự kiện / notification intent; Notification Orchestrator quyết định ai nhận, qua kênh nào, độ ưu tiên và độ tin cậy nào. Business module không gọi trực tiếp `sendEmail()`, `sendTelegram()`, `sendZalo()`, `sendWhatsApp()`. Adapter chỉ gửi, retry, đánh dấu thành công/thất bại và ghi log delivery; không chứa logic duyệt hay phân quyền (Comm ADR Mục 9.2–9.4, 9.8).
2. **Persist First, Execute Second.** Phải lưu notification, recipients, deliveries trước khi gửi; không gửi trước rồi lưu sau. Mọi notification đều phải được ghi log, bất kể gửi thành công hay thất bại (Pivot Phần VII Mục 3; Comm ADR Mục 9.9; SRPF Mục 9.4). Thông báo hiển thị tạm thời trên UI không thay thế communication event (Phase 6B Mục 5.1).
3. **Tách gửi ngoài khỏi transaction.** Nên tạo notification record trong transaction nếu thông báo là phần quan trọng của business flow. Sau khi commit, background worker đọc `notification_deliveries`, gửi qua provider và cập nhật delivery status; lỗi email không được rollback nghiệp vụ chính (Prisma Doctrine Mục 6.3). Hàng đợi bất đồng bộ bảo đảm communication không chặn workflow (Comm ADR Mục 9.11).
4. **Outbox của tiến trình NP&OP cũ:** "Không đẻ bảng Outbox riêng. Ghi thẳng vào `notifications` gắn `correlation_id` cùng transaction." (RP/OP baseline Mục 5 [NFR-01]).
5. **Correlation và tenant.** `notifications.correlation_id` bắt buộc với thông báo phát sinh từ Business Process. Khuyến nghị `notifications.tenant_id` để truy vấn theo tenant, RLS, broadcast theo dòng họ; chỉ thông báo hệ thống toàn cục mới có thể để `tenant_id` null (Prisma Doctrine Mục 9.2–9.3).
6. **System-Owned Communication First (Pivot 07/06/2026).** Hai tầng: Tier 1 chính thức gồm `IN_APP`, `WEB_PUSH`, `EMAIL`; Tier 2 là nhóm cộng đồng Zalo / Telegram / WhatsApp, tùy chọn và không thuộc đường gửi thông báo chính thức. Thứ tự ưu tiên: IN_APP → WEB_PUSH → EMAIL. Mọi thông báo nghiệp vụ phải lưu IN_APP; kênh khác lỗi thì hạ cấp về IN_APP (`WEB_PUSH` → `EMAIL` → `IN_APP`). Tham gia cộng đồng xã hội không ảnh hưởng đến việc duyệt, xác thực hay quyền nhận thông báo. Các adapter Zalo / Telegram / WhatsApp được hoãn, không bị loại bỏ; dữ liệu xã hội cũ giữ nguyên theo **Soft Freeze** (Pivot Phần I Mục 4–8, Phần II BR1–BR5, Phần VIII Mục 5, Phần IX Mục 6).
7. **Phân loại thông báo.** Type A Security, Type B Approval Workflow (`USER_REGISTERED`, `USER_APPROVAL_PENDING`, `USER_APPROVED`, `USER_REJECTED`, `ROLE_CHANGED` — IN_APP bắt buộc), Type C Clan Participation, Type D System (Pivot Phần VIII Mục 3). Chính sách do `reliabilityPolicy.js`, `channelPolicy.js`, `routingPolicy.js` sở hữu (Phần VIII Mục 4).
8. **Tách khỏi xác thực.** Identity ≠ Communication; Communication ≠ Authentication (Comm ADR, PART IV — FINAL PRINCIPLE SUMMARY, D1–D2). Communication Core ghi nhận "Điều gì đã xảy ra?"; Security System xác minh đúng người (Phase 6B Mục 2.2).
9. **Ba chế độ CL theo từng `process_type`** (Post-OP 2.2.2 Mục 6, DRAFT-2): `NONE` — không tạo hàng CL; `SILENT` — lưu `notifications` nhưng không tạo delivery kênh ngoài; `DELIVER` — ghi đủ 3 bảng và gửi qua orchestrator + adapter. Không phải mọi BL đều sinh CL; CL là vòng đời của tin nhắn, không phải bản sao của BL.

**Tiến trình phát triển của doctrine:** `Doctrines docs/Ledgers/15-May-2026_EGAL_Architecture_Bible.md` (15/05/2026) là biên niên kiến trúc EGAL, tập trung UX cho người cao tuổi và nguyên tắc Q1 bảo toàn luồng đã qua UAT (PART IX Mục 9.3 của bản gộp sau); tài liệu này không định nghĩa Business Ledger hay Communication Ledger. Comm ADR (03/06/2026) đưa ra Unified Communication Layer đa kênh. Pivot (07/06/2026) chuyển sang kênh hệ thống sở hữu. Phase 6B (07/06/2026) chỉ cho phép silent emit với `executeImmediately = false`; gửi thật (`EMAIL`, `WEB_PUSH`) được để cho Phase 7 (Mục 2.1, 7, 8). Các quy tắc silent-only của Phase 6B vì vậy là quy tắc của riêng pha đó.

### 7.3. Liên kết giữa Business Ledger, Communication Ledger, NOP, MFO và Family Tree Doctrine

**Luồng chuẩn** (Prisma Doctrine Mục 11.1, XVI):

```text
Context → Authorization → Transaction
→ Domain mutation → Business Process Log → Audit Log → Notification record
→ (commit) → Async delivery qua adapter → cập nhật delivery status

Truy vết: onboarding_cases → business_process_logs → audit_logs
          → notifications → notification_deliveries
```

`onboarding_cases.correlation_id`, `business_process_logs.correlation_id`, `audit_logs.correlation_id` và `notifications.correlation_id` là các trường nối các lớp (Prisma Doctrine Mục 5.1; Onboarding Doctrine, phần chi tiết Mục XI). `notification_recipients` và `notification_deliveries` nối về `notifications` qua quan hệ notification → recipient → delivery (Comm ADR Mục 14.11). Handoff vẫn ghi log riêng: "Mọi handoff ghi log: `anchor_level`/`anchor_type` gốc, `mfo_flow_id` đã kích hoạt, correlation_id." (handoff V1.2 Mục 6.4; AC-6). RBAC V1.3 Tầng 4 yêu cầu ghi vết bắt buộc vào `audit_logs` & `business_process_logs`; DEDUP v1.5 ghi `audit_logs` với `correlation_id` khi `unlink-user`; CED v1.1.0 bắt buộc `correlationId` ở Global Handler.

**Phạm vi của `correlation_id` — các nguồn không thống nhất:**

| Nguồn | Phạm vi `correlation_id` |
| :--- | :--- |
| Prisma Doctrine Mục 5.1, 5.3 | Một mã cho toàn bộ hoạt động thuộc cùng một Business Flow |
| Onboarding Doctrine, phần chi tiết Mục XI; RP/OP baseline Mục 0.0 | Một mã chính cho một onboarding case / toàn bộ vòng đời hồ sơ |
| SRPF Mục 2, 4, 6, 10 | Một Action quan trọng = một Correlation mới; không dùng 1 mã cho cả process dài |
| C6 Mục 4 (tiến trình NP&OP cũ) | Tách hai lớp: **C-root** ở `onboarding_cases.correlation_id` (không đổi theo action) và **C-action** ở `business_process_logs`, `notifications`, `audit_logs`. `SAVE_DRAFT` không sinh C; C-action không ghi đè C-root |
| handoff V1.2 Mục 6.7 | Cửa hứng chống kích hoạt trùng theo `correlation_id` **hoặc** `op_case_id` (G-19) |

**Ánh xạ theo luồng NOMP.** Cột "Hiện trạng NOP / MFO" chỉ ghi điều đặc tả NOP/MFO nêu. Cột "Doctrine tham chiếu" là quy tắc chung hoặc quy tắc của tiến trình cũ; NOMP **không** tự đặt tên sự kiện mới cho NOP.

| Điểm trong luồng | Hiện trạng trong đặc tả NOP / MFO | Doctrine tham chiếu |
| :--- | :--- | :--- |
| NOP PR3-Gate / OTP / Referrer | Guest xác thực ở PR3-Gate (mật khẩu, Turnstile, honeypot); EEU đã đăng nhập được miễn; ANC-0 bắt buộc Referrer (`NOP-AMEND-001` v3.1.3; `NOP-BPA-001` Mục 2). Không mô tả ghi ledger cho các bước này | Phase 6B Mục 2.2 tách Communication khỏi xác minh danh tính; Prisma Doctrine Mục 7.4 cấm ghi OTP vào metadata. RP/OP baseline [FUNC-02] có log `ONBOARDING_REVISION_REQUEST` và notification `ONBOARDING_REVISION_REQUESTED` khi referrer đã mất. Onboarding Doctrine, phần chi tiết Mục IX đề xuất `CLAN_INVITATION`, `CLAN_JOIN_REQUEST` |
| NOP nộp hồ sơ (PR4) | Chuyển `SUBMITTED` hoặc `DISPUTED` và gửi thông báo cho Ban Quản trị dòng họ (`NOP-BPA-001` Mục 2) | Log `ONBOARDING_SUBMIT`; notification `ONBOARDING_SUBMITTED`, `ADMIN_ACTION_REQUIRED` tới CLAN_ADMIN (Onboarding Doctrine, phần chi tiết Mục X.4) |
| NOP `NEEDS_REVISION` | Lưu bút phê vào `revision_history[]`, hạn 72h (`NOP-AMEND-003` DELTA-10, DELTA-11). Không nêu thông báo hoặc BPL khi Admin trả lại | Log `ONBOARDING_REVISION_REQUEST`; notification `ONBOARDING_REVISION_REQUESTED` tới User (Onboarding Doctrine, phần chi tiết Mục X.5) |
| Guest nộp lại | Backend tự động gửi thông báo in-app và/hoặc email (nếu kênh đã bật) tới toàn bộ `CLAN_ADMIN` của tenant (`NOP-AMEND-003` DELTA-14, tham chiếu `notifications`; AC-AMEND-15). Không nêu `correlation_id` | SRPF Mục 4, 6, 9.3–9.4: Action mới → Correlation mới → BPL; communication đi qua Orchestrator với cùng Correlation |
| NOP `APPROVE` | Transaction trong `NOP-DA-001` Mục 2 liệt kê `members`, `addresses`, `user_member_links`, `MFO_BOOTSTRAP_SEED`; **không liệt kê** BPL, audit hay notification | Onboarding Doctrine, phần chi tiết Mục X.6, XII: transaction duyệt gồm business log, audit log, `notifications`, `notification_recipients`; thông báo `ONBOARDING_APPROVED` |
| NOP từ chối / `SOFT_REJECTED` / `REOPEN` | Quá 72h tự chuyển `SOFT_REJECTED` khi mở trang hoặc gọi API nộp lại (`NOP-AMEND-003` DELTA-10); không nêu ledger hay thông báo | `ONBOARDING_REJECT`, `ONBOARDING_CASE_EXPIRE`, `ONBOARDING_CASE_REOPEN` (Onboarding Doctrine Mục XV.1); `ONBOARDING_REJECTED` (phần tóm lược Mục VIII); `USER_REJECTED` bắt buộc IN_APP (Pivot Phần VII Mục 5) |
| Liên hệ `CLAN_ADMIN` trước khi khai | `/onboarding/connect` tùy chọn, hiển thị Zalo/Telegram/WhatsApp qua `tenant_social_spaces` (`NOP-AMEND-003` DELTA-13) | Khớp với Tier 2 tùy chọn của Pivot; các kênh này không thay thế thông báo chính thức |
| Cửa hứng NOP → MFO | Ghi log `anchor_level`/`anchor_type`, `mfo_flow_id`, correlation_id (handoff V1.2 Mục 6.4); không nêu tên bảng log và không nêu Communication Ledger | Prisma Doctrine Mục 6.2, 7.1 |
| MFO Cửa 1 / Cửa 2 | Mọi chuyển dịch ở Cửa 1 và Cửa 2 ghi `attempt_no`, `correlation_id`, BPL và `audit_logs`; `SAVE_DRAFT` không sinh correlation; nộp Cửa 1 phát thông báo tới Admin (`BFA/MFO/MFO Core Lifecycle 2.0.md` Phần 2 Mục 6 và báo cáo SRPF). Adaptive auto-advance ghi `submission_history` và `audit_logs` (`PLAN-MFO-2026-IMPLEMENTATION-V3.0.md` Mục 2.3). Lô `DRAFT` hết grant → `CANCELLED` và gửi thông báo cho EU (`PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` Mục 6) | SRPF Mục 4: mỗi Correlation phải ghi vào Business Ledger; communication (nếu có) qua Orchestrator, cùng Correlation |
| MFO Cửa 2 ghi sổ | `executeGate2DbMutation` ghi `self_approved: true` vào `business_process_logs` khi tự duyệt; tạo `members`, `marriages`, `citations`, `parentages`, `evidence_links` (`PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.3-FINAL.md` Mục 3.3). Danh sách bước này không nêu audit trước/sau cho từng bảng hoặc notification | Prisma Doctrine Mục 7.2 (Tree operation), 8.2 |
| Family Tree Doctrine | TFD P-09: thay đổi quan trọng phải có người thực hiện, thời điểm, nội dung trước/sau và lý do hoặc tham chiếu yêu cầu sửa đổi (`TFD-001` P-09). FTDI 1.0.5 Mục 4.1 xếp `audit_logs` vào lớp Governance; Mục 6.4 yêu cầu Service Mapper của OP inject audit log khi đồng bộ `parentages` | `citations` / `Source` cho biết quan hệ phả hệ **dựa trên chứng cứ nào**; BPL và audit cho biết **ai đã xử lý và dữ liệu đổi thế nào**. Hai loại vết bổ sung cho nhau. Quyền phát tin toàn tộc thuộc Trưởng tộc / Hội đồng (VOL I-02 Mục 6.2); điểm vinh danh của Communication & Honor Domain không được dùng để cấp quyền hay duyệt (VOL II-07 INV-01) |

Lịch sử bút phê và yêu cầu hiển thị lịch sử cho EU / Admin: xem [07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md) Mục 2–4.

**Khoảng trống tài liệu cần kiểm tra.** Các đặc tả lõi của NOP (`NOP-BPA-001`, `NOP-DA-001`, `NOP-IP-001`, `NOP-UXD-001`, `NOP-HANDOVER-001`, `NOP-AMEND-001..003`; cả bản `.md` và `.docx`) **không nhắc đến Business Ledger hay Communication Ledger** và không nêu `business_process_logs` hay `correlation_id`; chỉ `NOP-AMEND-003` DELTA-14 nhắc bảng `notifications`, còn `NOP_Amendment_DEDUP-Final.md` có yêu cầu ghi audit/BPL. Handoff V1.2 và các đặc tả MFO hiện hành (BPMN 1.7, Unified 5L V3.2, E2E SPEC V2.3, E2E IMPL V2.3) không quy định Communication Ledger cho từng sự kiện Cửa 1 / Cửa 2. Chỉ các tài liệu MFO cũ hơn nhắc điều này: `BFA/MFO/MFO Core Lifecycle 2.0.md` (Communication Hook) và bản phác thảo `BFA/MFO/Đặc tả Chu trình Trình và Thẩm tra Khung 5L.md` (`src/modules/mfo/mfo.ledger.js`). Vì vậy, **Bước 2 bắt buộc rà soát code BE** để xác định NOP, cửa hứng và MFO có thực sự ghi hai sổ hay không.

**Các khác biệt giữa tài liệu nguồn (chưa chọn phương án; liên quan G-24):**

| # | Khác biệt | Nguồn |
| :--- | :--- | :--- |
| L-01 | Phạm vi `correlation_id`: theo cả hồ sơ hay theo từng Action; cửa hứng dùng correlation để chống trùng | Xem bảng phạm vi ở trên; G-19 |
| L-02 | Kênh chính thức: Comm ADR 03/06 và Prisma Doctrine 25/06 còn nêu Zalo, Telegram (Prisma Mục 6.3); Pivot 07/06 chỉ coi IN_APP, WEB_PUSH, EMAIL là chính thức; VOL II-07 dùng SMS/PUSH/EMAIL/VOICE | Comm ADR Mục 3.3; Pivot Phần I; Prisma Doctrine Mục 6.3; VOL II-07 Mục 4.2 |
| L-03 | Cơ chế lưu: EGAL dùng 3 bảng notification và không tạo outbox riêng; Serie B dùng thực thể `CommunicationLedgerEntry`, `OutboundMessage`, bảng `communication_ledger`, bảng `business_ledger` và Outbox cục bộ. Post-OP 2.2.2 cấm tạo bảng `business_ledger` song song trong lát đó | Prisma Doctrine Mục 9.1; RP/OP baseline [NFR-01]; VOL II-06 Mục 10; VOL II-07 Mục 3.3, ADR-06, ADR-08; Post-OP 2.2.2 Mục 2 |
| L-04 | Mô hình trường notification: Comm ADR tách recipient, dùng `message`, `severity`; ví dụ Prisma Doctrine ghi trực tiếp `notifications.user_id`, `content`, `level`, `correlation_id`, `tenant_id` | Comm ADR Mục 14.7; Prisma Doctrine Mục 9.2 |
| L-05 | Transaction: Prisma Doctrine Mục 6.3 ghi notification record "nên" tạo trong transaction; Onboarding Doctrine, phần chi tiết Mục XII, bắt buộc `notifications` và `notification_recipients` trong transaction Approve + Merge; VOL II-07 ADR-01/ADR-05 nhấn mạnh truyền thông bất đồng bộ | Các mục tương ứng |
| L-06 | Cửa ghi tập trung: Post-OP 2.2.2 (DRAFT-2) cấm module gọi trực tiếp `tx.business_process_logs.create` hoặc `notifications.create`; ví dụ mẫu của Prisma Doctrine Mục 11.2 dùng trực tiếp các lệnh này | Post-OP 2.2.2 Mục 4–6; Prisma Doctrine Mục 11.2 |
| L-07 | Ý nghĩa `attempt_no`: số lần retry (Prisma Doctrine Mục 5.2, 12.1); thứ tự nhiều dòng BPL trong cùng request (BL Handover Mục 3); số vòng thẩm tra theo `correlation_id` (MFO Core Lifecycle 2.0 Phần 1 Mục VI) | Các mục tương ứng |
| L-08 | Hash chain là yêu cầu của Serie B nhưng vẫn là nợ kỹ thuật trong bản bàn giao 01/09/2026 | VOL II-06 Mục 6.4, ADR-05; BL Handover Mục 5 |
| L-09 | Onboarding Doctrine 24/06 tạo Member dự bị / nhánh dự bị trước khi duyệt; NOP INV-NOP-03 và RP/OP baseline [ARCH-01] cấm việc này | Onboarding Doctrine Mục I, IV; `NOP-BPA-001` Mục 1 |
| L-10 | Audit action: Prisma Doctrine dùng `UPDATE`, DEDUP dùng `UNLINK_USER`, MFO Core Lifecycle 2.0 và C6 dùng `THEM_MOI` / `CAP_NHAT` / `XOA` | Prisma Doctrine Mục 8.1; DEDUP Mục 3.3; Core Lifecycle 2.0 Phần 1 Mục VI; C6 Mục 6 |
| L-11 | Các tài liệu ledger đã rà chủ yếu mô tả thông báo gửi đi; không mô tả sổ riêng cho tin nhắn đến (inbound) từ Zalo/SMS/email | Comm ADR Mục 14; Prisma Doctrine Mục 9; Pivot |

**Điểm kiểm tra cho Bước 2 (BE & FE):**

| Mã | Điểm kiểm tra |
| :--- | :--- |
| LC-01 | BE: duyệt, trả lại, từ chối, nộp lại, REOPEN và tự chuyển `SOFT_REJECTED` của NOP có ghi `business_process_logs` và `audit_logs` trong cùng transaction với thay đổi trạng thái không? |
| LC-02 | BE: cửa hứng lưu log handoff vào bảng nào; `correlation_id` nào được chuyển tiếp sang MFO; truy ngược từ lô MFO Cửa 2 về hồ sơ NOP bằng khóa nào (L-01)? |
| LC-03 | BE: mọi chuyển dịch MFO Cửa 1 / Cửa 2, kể cả trả lại và auto-advance, có BPL không; Cửa 2 có `audit_logs` với `old_data` / `new_data` cho các bảng phả hệ không? |
| LC-04 | BE: ghi ledger lỗi thì transaction có rollback không; còn caller nào ghi ledger ngoài `tx` không (BL Handover Mục 4–5)? |
| LC-05 | **BE: kiểm tra Communication Ledger**, vì đặc tả NOP/MFO chưa quy định đầy đủ — xác định với từng sự kiện NOP (nộp, trả lại, nộp lại, duyệt, từ chối, OTP, referrer) và MFO (Cửa 1, Cửa 2, trả lại, duyệt) có lưu `notifications` không, thông báo có đi qua Orchestrator không, có `correlation_id` khớp BPL và `tenant_id` đúng không. |
| LC-06 | BE: gửi email / web push / Zalo có xảy ra sau commit không; lỗi provider có làm rollback hoặc mất notification không; retry có gửi trùng không; kênh sử dụng thực tế theo Comm ADR, Pivot hay Serie B (L-02)? |
| LC-07 | BE: tenant isolation của cả ba sổ, kể cả background worker và Multi-Home `CTX-04`; metadata có chứa OTP, token hoặc dữ liệu nhạy cảm không (G-21, G-27)? |
| LC-08 | BE: không có đường sửa / xóa cứng ledger; `process_type` của NOP và MFO có đủ trong enum DB, enum Prisma và validator không? |
| LC-09 | FE: timeline cho EU / Admin có hiển thị đầy đủ các vòng và trạng thái thông báo không; UI có chỉ đọc lịch sử hay còn phụ thuộc trạng thái khác (xem 07)? |

## 8. Bất biến NOP (INV-NOP)

| Mã | Nội dung | Nguồn |
| :--- | :--- | :--- |
| INV-NOP-01 | Một cổng LP (`/auth`); khai hộ chỉ cho EEU | BPA-001 |
| INV-NOP-02 | Pre-NOP Triage → FTBD | BPA-001 |
| INV-NOP-03 | Không sinh `DU_BI` trong `members`, không gắn chi tạm trước APPROVE | BPA-001 |
| INV-NOP-04 | Cho phép neo/khai tiền nhân, hôn phối đã khuất hoặc chưa có tài khoản | BPA-001 |
| INV-NOP-05 | CLAN_SETUP / CTX-05 bắt buộc cả SĐT và Email | BPA-001 |
| INV-NOP-06 | Single Active Case; DISPUTED do Admin chọn hồ sơ thắng | BPA-001 |
| INV-NOP-07 | Zero Guest DB Enumeration & Admin Final Anchor Authority | AMEND-002 |

## 9. Bất biến MFO (INV-01..08, Unified 5L V3.2)

INV-01 No Chaining Before Anchoring · INV-02 Unanchored Grant & Quota · INV-03 Proxy Anchored-Only · INV-04 Adaptive Auto-Advance · INV-05 Gate 2 Concretization Completeness · INV-06 Early DFS Cycle Check · INV-07 Anchor Override Justification · INV-08 Layer-2 Assertions Preservation.

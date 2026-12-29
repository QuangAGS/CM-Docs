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

## 7. Audit / Ledger / SRPF

- Handoff: "Mọi handoff ghi log: `anchor_level`/`anchor_type` gốc, `mfo_flow_id` đã kích hoạt, correlation_id." (Mục 6.4; AC-6)
- Prisma Usage Doctrine: mọi thao tác phải có `correlation_id`, Business Process Ledger, Audit Ledger khi dữ liệu thay đổi.
- RBAC V1.3 Tầng 4: ghi vết bắt buộc vào `audit_logs` & `business_process_logs`.
- DEDUP v1.5: append-only audit; Unmerge ghi thêm bản ghi `UNMERGE`; `unlink-user` ghi `audit_logs` với `correlation_id`.
- SRPF v1.0: khung chuẩn cho vòng revision, Correlation, Business Ledger — áp dụng cho các vòng `NEEDS_REVISION`.
- CED v1.1.0: `correlationId` bắt buộc ở Global Handler.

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

# NOMP-MASTER — Đặc tả tổng hợp NOP + MFO Process

| Thuộc tính | Giá trị |
| :--- | :--- |
| Phiên bản | NOMP 1.0.0 — Bước 1 Whole Review NOP-MFO |
| Ngày | 2026-12-29 |
| Nguồn | `CM-Docs` `main` @ `b605160` ("WHOLE REVIEW") |
| Chỉ mục & truy vết nguồn | [README.md](./README.md) |
| Mô-đun chi tiết | [01 Vision](./01-VISION-AND-DOCTRINE.md) · [02 Business Process](./02-END-TO-END-BUSINESS-PROCESS.md) · [03 ANC & flow](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md) · [04 Bất biến](./04-GOVERNANCE-INVARIANTS.md) · [05 Amendment](./05-FROZEN-AMENDMENTS-REGISTRY.md) · [06 Gaps](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md) · [07 BPM chi tiết & dữ liệu UI](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md) |
| Báo cáo Bước 2 (Review BE/FE `cmcodes` @ `94079c1`) | [Gaps Analysis Report](./REPORTS/STEP2-GAPS-ANALYSIS-REPORT.md) · [Implementation Plan](./REPORTS/STEP2-IMPLEMENTATION-PLAN.md) |
| Báo cáo rà soát triển khai Bước 2 (`cmcodes` @ `c0aa98b`) | [Implementation Review Report](./REPORTS/STEP2-IMPLEMENTATION-REVIEW-REPORT.md) — hoàn thành ~35%, chưa sẵn sàng deploy |

Tài liệu này đọc độc lập được. Mỗi mục ghi nguồn và liên kết tới mô-đun chi tiết. Khi nguồn mâu thuẫn, tài liệu ghi nhận Gap (mã `G-xx`) thay vì tự chọn phương án.

---

## 1. Tổng quan và vị trí trong Family Tree Doctrine ([01](./01-VISION-AND-DOCTRINE.md))

**NOMP = NOP + MFO Process**: chuỗi nghiệp vụ từ khi một người bắt đầu gia nhập dòng họ hoặc lập dòng họ mới bằng **NOP (New Onboarding Process)** đến khi dữ liệu phả hệ được thẩm định và ghi sổ qua **MFO (My Family Organization / 5L Pipeline)**, gồm điểm nối **cửa hứng NOP → MFO**.

- **Tiến trình cũ:** RP/OP (Register Process / Onboarding Process). FTDI 1.0.5 ghi RP/OP đã CLOSED và yêu cầu không phá vỡ máy RP/OP đã hoàn thành. Repo không dùng ký hiệu "NP&OP" (G-20).
- **Tiến trình mới:** NOP v3.1.0-FINAL-FROZEN (14/12/2026), một chuỗi liền LP → PR1 → PR2 → PR3 → PR4, không chia hai bước. `NOP-IP-001` Slice 5 gỡ dead-code RP/OP.
- **MFO phát triển độc lập trước:** đặc tả E2E V2.1–V2.3 vẫn mô tả đầu vào RP/OP với `rap_seed`. Cửa hứng cho NOP được đặc tả ngày 26/12/2026 trong `AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen` V1.2.
- **Nền tảng Doctrine:** TFD Core (P-01 định danh ổn định, P-02 không suy diễn khi thiếu chứng cứ, P-04 nguồn gắn với mệnh đề, P-09 truy nguyên); FTDI 1.0.5 (`parentages` là nguồn sự thật, Source Tier 1–4, Cycle Detection Fail-Closed, advisory lock topology); RBAC-ReBAC V1.3 (4 tầng quyền).

Vấn đề mà cửa hứng giải quyết (handoff V1.2 Mục 2): NOP phân loại 6 cấp ANC rõ ràng, còn MFO dùng `lotMode` + `anchorRelationType` rời, không map 1-1; `mfo.gate2.js` bắt `resolvedAnchorMemberId` cho UNANCHORED; `nopHandoff.service.js` dùng `spaf.anchor_type` phẳng, mặc định `'ANC-0'`.

## 2. Business Process tổng thể ([02](./02-END-TO-END-BUSINESS-PROCESS.md))

```mermaid
flowchart LR
    LP[/auth/] --> NOP[NOP: Pre-NOP Triage → FTBD CTX-01..06<br/>→ PR3-Gate → SUBMITTED]
    NOP --> ADM{Clan Admin<br/>DEDUP + đối chiếu neo}
    ADM -->|NEEDS_REVISION 72h| NOP
    ADM -->|APPROVE| SEED[members DU_BI / CHINH_THUC<br/>MFO_BOOTSTRAP_SEED]
    SEED --> HG{{Cửa hứng<br/>resolveMfoFlowFromNop}}
    HG -->|không hợp lệ| X[INVALID_NOP_ANCHOR_LEVEL]
    HG -->|ANC-0 thiếu granted_generation| Y[GRANTED_GENERATION_REQUIRED]
    HG --> FLOW[mfo_flow_id lưu bền vững]
    FLOW --> G1[Cửa 1: khung ý đồ]
    G1 --> G2[Cửa 2: chi tiết + ghi sổ]
    G2 -->|ANC-1..4, ANC-ROOT| CORE[(Cây Chính)]
    G2 -->|ANC-0| FLOAT[(Cụm nổi ANC-0)]
    FLOAT -. CLAN_ADMIN gắn sau .-> CORE
```

### 2.1. Pha A — NOP
- Chuỗi: LP (`/auth`) → PR1 → PR2 (Pre-NOP Triage Câu 0 → Câu n, FTBD) → PR3 → PR4. NOP-AMEND-001 v3.1.3 chia 3 nhánh đầu vào (a/b/c) và dời xác thực sang PR3-Gate.
- CTX-01 MEMBER_JOIN+NEW_PROFILE; CTX-02 SELF_CLAIM/ANC-1; CTX-03 PROXY_REGISTER; CTX-04 MULTI_HOME_JOIN; CTX-05 CLAN_SETUP+ROOT_INIT/ANC-ROOT; CTX-06 NEEDS_REVISION.
- Admin: DEDUP v1.5 (ngưỡng ≥ 75); đối chiếu điểm neo ANC-2/3/4 với 3 quyết định `CONFIRMED_ANCHOR` / `NEEDS_REVISION` / `DOWNGRADE_TO_ANC0`; NEEDS_REVISION 72h, quá hạn → `SOFT_REJECTED`.
- APPROVE (DA-001): `members` `DU_BI` cho ANC-0/2/3/4, `CHINH_THUC` cho ANC-1/CLAN_SETUP; `user_member_links` `DA_DUYET` cho ANC-1/CLAN_SETUP, `DRAFT` (Sandbox) cho ANC-0/2/3/4; lưu `MFO_BOOTSTRAP_SEED` chứa `prefilled_family_spf`.

### 2.2. Pha B — Cửa hứng
1. Đọc `seed.anchor_level ?? seed.anchor_spec?.anchor_level ?? seed.anchor_type ?? spaf.anchor_level ?? spaf.anchor_spec?.anchor_level ?? spaf.anchor_type`.
2. Map alias về ANC chuẩn.
3. Không hợp lệ → `INVALID_NOP_ANCHOR_LEVEL`, không fallback âm thầm.
4. Idempotency theo `correlation_id` / `op_case_id`.
5. `UNANCHORED_5L` thiếu `granted_generation` → `GRANTED_GENERATION_REQUIRED`.
6. Lưu `mfo_flow_id` vào seed payload; audit anchor gốc, `mfo_flow_id`, `correlation_id`.

### 2.3. Pha C — MFO dual-gate
- Cửa 1 (Elder / Trưởng chi) duyệt khung ý đồ; Cửa 2 (`CLAN_ADMIN`) kiểm tra 100% chi tiết và ghi sổ. Adaptive: đủ chi tiết thì Cửa 1 duyệt xong tự chuyển `SUBMITTED_RESULT`.
- Trạng thái lô 5L (BPMN 1.7): DRAFT → SUBMITTED_PLAN → PLAN_APPROVED / SUBMITTED_RESULT → APPROVED; nhánh NEEDS_REVISION_PLAN, NEEDS_REVISION_RESULT, CANCELLED, REJECTED.
- Ghi sổ Cửa 2: Maker ≠ Checker, `members` + `created_by_member_id`, `marriages`, `citations` `MFO_TICKET::`, `parentages`, `evidence_links`, `recomputeGenerations`.

### 2.4. Pha D — Cụm dự bị / cụm nổi
ANC-0 sau Gate 2 là cụm nổi hợp lệ; CLAN_ADMIN gắn sau thủ công, tái dùng ANC-3 / ANC-4. Tài liệu có nhiều mô hình cụm chưa neo khác nhau (G-04, G-05).

## 3. Cấp điểm neo và ánh xạ flow ([03](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md))

| ANC | Alias | `mfo_flow_id` | `lotMode` | `members` khi NOP APPROVE | Link sau APPROVE | Sau Cửa 2 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ANC-0 | UNANCHORED_5L | `UNANCHORED_5L` | UNANCHORED | `DU_BI` | DRAFT, EP null | Cụm độc lập, root không cha/mẹ, generation = `granted_generation`, không bắt neo |
| ANC-1 | SELF_ANCHOR | `SELF_CLAIM` | ANCHORED | `CHINH_THUC` | DA_DUYET, EP = target | Gắn vào member có sẵn (SAME_PERSON) |
| ANC-2 | SPOUSE_ANCHOR | `SPOUSE_ANCHOR` | ANCHORED | `DU_BI` | DRAFT, EP = spouse | Marriage với điểm neo |
| ANC-3 | PARENT_ANCHOR | `PARENT_ANCHOR` | ANCHORED | `DU_BI` | DRAFT, EP = parent | Parentage dưới điểm neo (AS_CHILD_OF_ANCHOR) |
| ANC-4 | ANCESTOR_ANCHOR | `ANCESTOR_BRIDGE` | ANCHORED | `DU_BI` | DRAFT, EP = ancestor | SPF cha/mẹ làm cầu nối |
| ANC-ROOT | CLAN_SETUP | `CLAN_SETUP` | CLAN_SETUP | `CHINH_THUC` | DA_DUYET | Khởi tạo dòng họ mới; auto-pass Gate 1 nếu đủ điều kiện (G-11) |

- `anchorRelationType` (Unified 5L V3.2): `AS_CHILD_OF_ANCHOR`, `AS_SPOUSE_OF_ANCHOR`, `AS_SIBLING_OF_ANCHOR`, `SAME_PERSON_AS_ANCHOR`. Handoff không lập bảng theo ANC (G-15).
- `anchor_spec` (DA-001): `anchor_level`, `anchor_type`, `anchor_member_id`; AMEND-002 thêm `declared_anchor_role`, `anchor_resolution_status`.
- **Baseline đã chốt (Hybrid):** `G-01` giữ chuẩn `ANC-2 = SPOUSE_ANCHOR`, `ANC-3 = PARENT_ANCHOR`; `G-02` `DOWNGRADE_TO_ANC0` bắt buộc ghi đè cả `anchor_level` lẫn `anchor_type` về `'ANC-0'`; `G-03` miễn `resolvedAnchorMemberId` tại Cửa 2 cho `UNANCHORED_5L` (`ANC-0`).

## 4. Bất biến quản trị ([04](./04-GOVERNANCE-INVARIANTS.md))

| Nhóm | Quy tắc chính |
| :--- | :--- |
| Dual-gate | Cửa hứng không thay thế Gate 1/2; Maker ≠ Checker (403 `MAKER_CHECKER_VIOLATION`, hoặc một người giữ quyền thì `review_note` ≥ 10 và `self_approved: true`); dual-write `parentages` chỉ khi có quan hệ cha-con |
| Fail-Closed | Cửa hứng từ chối ANC không hợp lệ; không fallback âm thầm; cycle detection; INV-01..08 của MFO; Single Active Case 429 |
| Tenant | STRICT thiếu ALS và không `allowUnscoped` → throw S0.1 (G-21) |
| Multi-Home | Một `users` thuộc nhiều `tenants` qua `user_member_links` (AuthZ SSOT); cấm dùng `users.tenant_id`/`users.member_id`; switch qua `activeTenantId` (kế thừa TTL), Heavy-Write Guard tái kiểm `DA_DUYET`; NOP hỗ trợ `CTX-04 MULTI_HOME_JOIN` (xem 04 Mục 3.2 & G-27) |
| Idempotency | `correlation_id` / `op_case_id` (G-19); `rap_seed` tiêu thụ một lần |
| Persistence | `mfo_flow_id` trong seed payload; `MFO_BOOTSTRAP_SEED`; `smp_staging_data`; ESAP prefill từ `onboarding_cases.metadata.spaf`; `created_by_member_id` |
| Business Ledger / Audit | `business_process_logs` ghi process, actor, kết quả, `attempt_no` và snapshot; `audit_logs` ghi `old_data` / `new_data`. Ghi cùng transaction với thay đổi nghiệp vụ chính thức; chỉ ghi thêm, không xóa vật lý; gắn Tenant Context. Handoff ghi log `anchor_level`/`anchor_type`, `mfo_flow_id`, `correlation_id`; `correlationId` bắt buộc (CED v1.1.0); SRPF cho vòng revision; phục vụ TFD P-09. Zero Ledger Pollution: không ghi dữ liệu chưa duyệt vào bảng cốt lõi (xem [04 Mục 7.1](./04-GOVERNANCE-INVARIANTS.md#7-business-ledger-communication-ledger--srpf)) |
| Communication Ledger | `notifications` → `notification_recipients` → `notification_deliveries`; persist trước khi gửi, `correlation_id` bắt buộc cho thông báo từ Business Process, gửi kênh ngoài bất đồng bộ sau commit. Sau Pivot 07/06/2026, kênh chính thức là IN_APP, WEB_PUSH, EMAIL; Zalo/Telegram/WhatsApp là kênh cộng đồng. **Đặc tả lõi NOP, handoff và MFO hiện hành chưa quy định đầy đủ Communication Ledger → Bước 2 phải rà code BE** (xem [04 Mục 7.2–7.3](./04-GOVERNANCE-INVARIANTS.md#7-business-ledger-communication-ledger--srpf)) |

Mã lỗi cửa hứng: `INVALID_NOP_ANCHOR_LEVEL`, `GRANTED_GENERATION_REQUIRED`. Mã lỗi NOP: `ACTIVE_CASE_LIMIT_EXCEEDED`, `DRAFT_VERSION_CONFLICT`, `ACCOUNT_NEEDS_REVISION`. Mã lỗi MFO: `UNANCHORED_GRANT_REQUIRED`, `INCOMPLETE_SKELETON_NODES`, `CYCLE_DETECTED_EARLY`, `ANCHOR_OVERRIDE_REASON_REQUIRED`, `MAKER_CHECKER_VIOLATION`.

## 5. Amendment ([05](./05-FROZEN-AMENDMENTS-REGISTRY.md))

- NOP: AMEND-001 v3.1.3, AMEND-002 v3.1.4, DEDUP v1.5, AMEND-003 v3.1.6 trên nền v3.1.0-FINAL-FROZEN.
- Cửa hứng: `AMEND-MFO-2026-02-NOP-HANDOFF-GATE` V1.2 Frozen (trùng mã với ENTITY-RESOLUTION, G-13).
- MFO: CANVAS-LINK 5.4, UNIFIED-5L V3.2, ENTITY-RESOLUTION 2.2, SCORING 2.1, ESAP 2026-04 (`FINAL-FROZENDRAFT`, G-14), Core 2.0 Amendment 1–5, MFO-DOCTRINE-3.0.
- RP/OP & tenant: `AMEND-RP-OP-2026-03-BASELINE` 7.1 Frozen, Multi-Home Context Isolation (Draft), RBAC V1.3.

## 6. Gap chính cho Bước 2 ([06](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md))

| ID | Mức | Nội dung |
| :--- | :---: | :--- |
| G-01 | Cao *(Đã quyết định)* | **Đã chốt:** Giữ chuẩn `ANC-2 = SPOUSE_ANCHOR`, `ANC-3 = PARENT_ANCHOR` |
| G-02 | Cao *(Đã quyết định)* | **Đã chốt:** `DOWNGRADE_TO_ANC0` bắt buộc ghi đè cả `anchor_level` lẫn `anchor_type` |
| G-03 | Cao *(Đã quyết định)* | **Đã chốt:** Ngoại lệ `UNANCHORED_5L` (`ANC-0`) không bắt buộc `resolvedAnchorMemberId` tại Cửa 2 |
| G-04/G-05 | Cao | Nhiều mô hình cụm chưa neo; `provisional_trees` cần neo để `READY_FOR_GATE2` |
| G-06 | Cao | `granted_generation` bắt buộc cho ANC-0 nhưng NOP không định nghĩa |
| G-07 | Cao | INV-02 bắt `UNANCHORED_GRANT`; NOP ANC-0 không có grant |
| G-12 | Trung bình *(Đã quyết định)* | **Đã chốt:** Dùng 6 trạng thái + 3 cờ (`plan_ok`, `result_submitted`, `result_ok`) làm chuẩn đối chiếu chính |
| G-29 | Trung bình | `nopHandoff.service.js` mặc định `anchor_type = 'ANC-0'` trái Fail-Closed |

Tổng cộng 29 gap được liệt kê trong [06](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md), mỗi gap có điểm cần kiểm tra ở Bước 2.

## 7. BPM chi tiết và yêu cầu dữ liệu UI/UX ([07](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md))

Tài liệu 07 tách rõ **(a) hiện trạng theo tài liệu nguồn** và **(b) yêu cầu chuẩn NOMP bắt buộc** (hợp đồng đích cho Bước 2).

- **Máy trạng thái:** NOP (`DRAFT`, `SUBMITTED` / `CHO_DUYET`, `UNDER_REVIEW`, `NEEDS_REVISION` ↔ nộp lại, `DISPUTED`, `APPROVED`, `SOFT_REJECTED` sau 72h, `REOPEN`, `PERMANENT_REJECTED`, `CANCELLED`; 423 `ACCOUNT_NEEDS_REVISION`; `draft_version` / 409 `DRAFT_VERSION_CONFLICT`); MFO lấy chuẩn **6 trạng thái** (`DRAFT`, `PENDING`, `UNDER_REVIEW`, `NEEDS_REVISION`, `APPROVED`, `REJECTED`) + **3 cờ** (`plan_ok`, `result_submitted`, `result_ok`) làm chuẩn đối chiếu chính (G-12 đã quyết định) với vòng lặp Cửa 1 và Cửa 2; `provisional_trees`. Ngữ nghĩa vòng lặp chuẩn NOMP: trình → trả lại (bút phê theo mục) → sửa & trình lại → duyệt lại → kết thúc, không ghi đè lịch sử vòng cũ.
- **Dữ liệu lịch sử:** NOP `revision_history[]` (`admin_section_notes`, `guest_section_replies`); MFO `init_scs` / `review_scs` / `review_rounds[]` / `current_attempt`; BPL `business_process_logs` với `attempt_no` và `correlation_id`; `audit_logs`.
- **Ba hợp đồng UX/dữ liệu bắt buộc:** (1) ở mỗi vòng lặp, cả EU lẫn Admin xem được toàn bộ bút phê của các vòng trước; (2) EU phải phản hồi theo từng mục bút phê, không chỉ nhận xét chung (NOP đã bắt buộc theo AMEND-003 DELTA-12; MFO chưa có); (3) UI Admin / CLAN_ADMIN hiển thị lịch sử vòng, phản hồi từng mục của EU, khác biệt trước/sau và ngữ cảnh `user_member_links` / `profile_edit_grants` / `mfo_flow_id` / `granted_generation`.
- **Elder Support ([07 Mục 3.4](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md)):** theo ACXD và SRPF bất biến 9, giao diện cần chữ lớn, tương phản cao, nút lớn, tiếng Việt dễ hiểu và đọc to được hướng dẫn, cảnh báo, lỗi. NOP dùng chữ body 17px, nút ≥ 52px, ô nhập ≥ 48px, có nút nghe hướng dẫn và nghe lại, cấm Toast tự tắt; MFO Screen Design V2.3 dùng chữ chính ≥ 16px, Card có nút [Nghe]; MFO FE Doctrine 2.1 dùng nút ≥ 48px. AI chỉ kiến nghị, con người quyết định. Khai hộ `CTX-03` chỉ mở cho EEU.
- **Mobile-First ([07 Mục 3.4](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md)):** NOP thiết kế cơ sở 360px một cột, mở rộng từ ≥ 768px; mất mạng thì lưu vào `sessionStorage`. MFO dùng một cột 360px–390px, Card gập/mở, Sticky Bottom Bar kèm `pb-28`, cấm phụ thuộc hover. LEVEL D2 và kiến trúc Serie B giới hạn payload di động ở mức 100 KB. Các nguồn còn khác nhau về cỡ chữ, kích thước nút, tương phản và cách hiển thị cảnh báo; xem 9 khác biệt UX-D01..UX-D09 và 13 điểm kiểm tra FE UX-C01..UX-C13 tại 07 Mục 3.4.4–3.4.5.
- **Fail-Closed:** chặn trả lại khi thiếu bút phê; chặn nộp lại khi còn mục bút phê chưa có phản hồi theo mục hoặc lệch phiên bản (409); chặn duyệt khi lịch sử thiếu / lệch vòng, thiếu quyết định theo mục, hoặc không ghi được BPL trong cùng transaction; UI khóa hành động khi không tải được lịch sử.
- **Đối chiếu SRPF — NOP:** không tài liệu NOP nào trích dẫn SRPF; vòng trả lại / nộp lại và bút phê theo mục khá đầy đủ từ `NOP-AMEND-003`, nhưng chưa quy định Correlation theo từng Action và BPL cho luồng chính ([07 Mục 6](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md)).
- **Đối chiếu SRPF — MFO:** `MFO Core Lifecycle 2.0`, Core Amendment 1 và `PLAN-MFO-2026-IMPLEMENTATION-V3.0` trích dẫn SRPF; `MFO-DOCTRINE-3.0` (thay thế Core 2.0), BPMN 1.7, Unified 5L, E2E và cửa hứng không trích dẫn. Cả hai tiến trình chưa nối thông báo với Orchestrator và Correlation; xem 10 điểm kiểm tra SRPF-01..SRPF-10 tại [07 Mục 6.3](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md).

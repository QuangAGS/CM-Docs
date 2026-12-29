# 01 — Tổng quan kiến trúc, Vision và vị trí của NOMP trong Family Tree Doctrine

[← Chỉ mục NOMP](./README.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [02 →](./02-END-TO-END-BUSINESS-PROCESS.md)

## 1. NOMP là gì

**NOMP = NOP + MFO Process**: bộ tài liệu hợp nhất mô tả toàn bộ chuỗi nghiệp vụ từ lúc một người bắt đầu gia nhập dòng họ (hoặc lập dòng họ mới) bằng **NOP (New Onboarding Process)** cho tới khi dữ liệu phả hệ của người đó được thẩm định và ghi sổ qua **MFO (My Family Organization / 5L Pipeline)**, bao gồm điểm nối giữa hai phân hệ — **cửa hứng NOP → MFO**.

NOMP được đặt trong ngữ cảnh **Family Tree Doctrine (TFD / FTDI)**: Cây Chính là SSOT phả hệ; mọi quan hệ cha–con ghi sổ phải truy nguyên được về `Source` / `Citation` và chịu `SelectionPolicy`.

## 2. Bối cảnh: NOP thay thế RP/OP

| Khía cạnh | Nội dung theo tài liệu nguồn | Nguồn |
| :--- | :--- | :--- |
| Tiến trình cũ | **RP/OP** (Register Process / Onboarding Process), còn gọi **RP&OP**. FTDI 1.0.5 ghi RP/OP "đã đạt UAT và đóng pha (CLOSED)" và đặt tôn chỉ "Không phá vỡ các máy Registration (RP) và Onboarding (OP) đã hoàn thành (CLOSED)". | `FTDI-PRACTICAL-SPEC-1.0.5.md` Mục 2, 6.1; `BFA/MFO/BFA-MFO-Doctrine-v1.3.0.md` ("RP/OP/SM CLOSED") |
| Tiến trình mới | **NOP** — "Tiến trình Gia nhập Mới", bộ 4 tài liệu v3.1.0-FINAL-FROZEN đóng băng 14/12/2026: `NOP-BPA-001`, `NOP-DA-001`, `NOP-UXD-001`, `NOP-IP-001`. | `NOP/` |
| Quan hệ thay thế | `NOP-IP-001` Slice 5: "Gỡ bỏ dead-code RP/OP cũ (JoinClanForm monolithic, merge endpoint cũ DEP-01/DEP-02)". | `NOP-IP-001` Mục 1 |
| NOP không chia hai bước | NOP là một chuỗi liền: LP (/auth) → PR1 → PR2 (Pre-NOP Triage → FTBD) → PR3 → PR4. `NOP-AMEND-001` dời bước tạo tài khoản/xác thực bot từ PR1 sang **PR3-Gate** nhưng không tách NOP thành hai tiến trình. | `NOP-BPA-001` Mục 2; `NOP-AMEND-001` v3.1.3 |
| MFO phát triển độc lập trước | Các đặc tả MFO hợp nhất đầu-cuối (V2.1–V2.3, 01–05/12/2026) vẫn mô tả đầu vào là "RP/OP Onboarding" với hạt giống `rap_seed`. Cửa hứng riêng cho NOP chỉ được đặc tả ngày 26/12/2026. | `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1/V2.3`; `AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen` |

> Bối cảnh review do người dùng nêu: "Tiến trình cũ NP&OP sẽ được thay thế bằng NOP sau UAT". Trong repo không có tài liệu nào dùng ký hiệu "NP&OP"; xem Gap G-20.

## 3. Vì sao cần cửa hứng (adapter) NOP → MFO

`AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen` V1.2 (STATUS: Frozen) nêu vấn đề:

| Nguồn | Phân loại | Vấn đề |
| :--- | :--- | :--- |
| NOP (frozen) | ANC-0, ANC-1, ANC-2, ANC-3, ANC-4, ANC-ROOT | Rõ ràng, có hành động tiếp theo riêng |
| MFO code | `lotMode` (ANCHORED / UNANCHORED / CLAN_SETUP) + `anchorRelationType` | Phân loại rời, không map 1-1 |
| `mfo.seed.js` | UN_EP / EP_LOCKED / CLAN_SETUP / MANUAL | Chưa gắn chặt với ANC |
| `mfo.gate2.js` | UNANCHORED bắt buộc `resolvedAnchorMemberId` | Lệch với thiết kế ANC-0 (cụm độc lập) |
| `nopHandoff.service.js` (thực tế) | Dùng trường phẳng `spaf.anchor_type` (mặc định `'ANC-0'`) | Chưa đồng bộ hoàn toàn với cấu trúc `anchor_spec.anchor_level` của DA-001 |

Mục tiêu cửa hứng: tôn trọng frozen baseline của NOP; phân loại 6 tình huống điểm neo thành điểm kích hoạt duy nhất cho các luồng MFO; cho phép pure ANC-0 tồn tại độc lập sau Gate 2; giữ nguyên dual-gate, audit, dual-write `parentages` phía sau; áp dụng Fail-Closed và Idempotency tại cửa hứng. Cửa hứng **chỉ làm phân loại + kích hoạt**; logic Gate 1/2 vẫn nằm phía sau.

## 4. Family Tree Doctrine — nền tảng mà NOMP phải tuân thủ

### 4.1. Nguyên tắc cốt lõi TFD (TFD-CORE-APPROVAL-1.0.0)

| Mã | Nguyên tắc | Ý nghĩa với NOMP |
| :--- | :--- | :--- |
| P-01 | Định danh ổn định | Một người = một bản ghi `members`; ANC-1 (SELF_ANCHOR) "không tạo member mới thừa" (handoff AC-3) |
| P-02 | Không suy diễn khi thiếu chứng cứ | Khớp với nguyên tắc cửa hứng "MFO không còn suy diễn lại loại điểm neo" |
| P-04 | Nguồn gắn với mệnh đề | Cửa 2 sinh `Citation` `MFO_TICKET::<id>` |
| P-05 | Mô hình quan hệ có kiểu | `parentages.relationship_type`: BIOLOGICAL, ADOPTIVE, FOSTER, STEPCHILD, OTHER |
| P-09 | Truy nguyên và lịch sử thay đổi | Audit handoff, `audit_logs`, `business_process_logs` |
| P-14 | Không xóa bất đồng | Lưu Assertion cạnh tranh; `UNRESOLVED_CONFLICT` khi đồng hạng Tier |

### 4.2. FTDI-PRACTICAL-SPEC-1.0.5 (Family Tree Core Engine)

- Quan hệ cha/mẹ–con quản lý bằng bảng `parentages` (nguồn sự thật mới); `members.father_id`/`mother_id` là legacy giữ song song (Dual-write G2).
- **Source Tier** trong `SelectionPolicy`: Tier 1 `CLAN_CANONICAL_BOOK` > Tier 2 `BRANCH_HEAD_ATTESTED` > Tier 3 `DELEGATED_INFORMANT` > Tier 4 `SELF_REPORTED`; đồng hạng mâu thuẫn → `UNRESOLVED_CONFLICT`.
- **Cửa 2 MFO** (`executeGate2DbMutation`): gán `members.created_by_member_id = submitter.member_id`; tạo `citations` (`locator = 'MFO_TICKET::' + ticket.id`); ghi `parentages` với `primary_citation_id`, `review_status = ACCEPTED`, `is_selected_for_lineage = (lotMode === 'ANCHORED')`; ghi `evidence_links`.
- **Cụm dự bị**: FTDI mô tả cụm `UN_EP` lưu dưới dạng `branches` với `status = PROVISIONAL`, `is_selected_for_lineage = false` cho tới khi ghép (`MERGED`) và chạy `GENERATION_RECOMPUTE`.
- **Safety Contract**: Cycle Detection Fail-Closed (`ACYCLIC_CONFIRMED` mới được commit); advisory lock `pg_advisory_xact_lock(hashtext('topology:' || tenant_id))`, `lock_timeout = '3s'`; Provisional Isolation.

### 4.3. ARCH-SPEC-RBAC-REBAC-2026-V1.3 (phân quyền 4 tầng)

| Tầng | Nội dung |
| :--- | :--- |
| Tầng 1 — Tư cách dòng họ | `user_member_links` (`user_id`, `tenant_id`) → `member_id`, `status = DA_DUYET`, `approved_ep_member_id` |
| Tầng 2 — Chức danh đương nhiệm | `member_offices` `status = HIEU_LUC`: TRUONG_HO, TRUONG_TOC, THU_QUY, BIEN_SOAN; TRUONG_NGANH, TRUONG_CHI, TRUONG_BRANCH |
| Tầng 3 — Sở hữu, ủy quyền, nguồn | `members.created_by_member_id`; `resolveEffectiveOwner()` khi người tạo qua đời; `profile_edit_grants` (`SUBTREE_EXPAND`, `UNANCHORED_5L`, …) kèm `default_source_id` |
| Tầng 4 — Policy & Constraint | Duyệt Cửa 1/2, ghi sổ `parentages` + `citations`, ghi `audit_logs` & `business_process_logs` |

Ràng buộc cứng của Trưởng họ / Trưởng tộc tại Cửa 2 theo RBAC V1.3: "**Không ghi sổ lô `UN_EP` khi `resolvedAnchorMemberId == NULL`**" và `Maker != Checker`. Ràng buộc này mâu thuẫn với ngoại lệ ANC-0 của handoff V1.2 — xem Gap G-03.

### 4.4. Multi-Home (Đa dòng họ)

Một người dùng (`users`) có thể tham gia nhiều dòng họ (`tenants`) thông qua bảng `user_member_links` (`users 1 — * user_member_links * — 1 tenants`). Ngữ cảnh đang làm việc không lấy từ `users.tenant_id` / `users.member_id` mà lấy từ JWT claims (`activeTenantId`, `activeMemberId`, `roleInTenant`) gắn vào ALS cho mỗi request và đổi qua `POST /api/auth/switch-context`. Trong NOP, trường hợp thành viên EEU gia nhập thêm dòng họ khác được xử lý qua `CTX-04 (MULTI_HOME_JOIN)`. Xem đặc tả chi tiết, ràng buộc S0.1 / Heavy-Write Guard và xung đột với MFO Doctrine v1.3 (Gap G-27) tại [04-GOVERNANCE-INVARIANTS.md Mục 3.2](./04-GOVERNANCE-INVARIANTS.md#32-kiến-trúc-multi-home-đa-dòng-họ--cô-lập-ngữ-cảnh).

### 4.5. Business Ledger & Communication Ledger

**Business Ledger** ghi lịch sử thực thi nghiệp vụ trong `business_process_logs` (ai thực hiện process nào, kết quả, lần thử) và lịch sử biến động dữ liệu trước/sau trong `audit_logs`, đáp ứng TFD P-09. Các thay đổi nghiệp vụ chính thức phải ghi cùng transaction với Business Process Ledger. **Communication Ledger** lưu thông báo, người nhận và kết quả gửi theo từng kênh trong `notifications`, `notification_recipients`, `notification_deliveries`; bản ghi thông báo được lưu trước, còn việc gửi qua kênh ngoài thực hiện bất đồng bộ sau commit. Các sổ liên kết với nhau bằng `correlation_id` và gắn với Tenant Context. Cả hai sổ cho phép truy nguyên xuyên suốt NOP → cửa hứng → MFO Cửa 1 → Cửa 2 → Cây Chính, tách biệt với trạng thái hiện tại của hồ sơ và với lớp projection hiển thị cây. Chi tiết, các khác biệt giữa tài liệu nguồn và điểm kiểm tra Bước 2: [04-GOVERNANCE-INVARIANTS.md Mục 7](./04-GOVERNANCE-INVARIANTS.md#7-business-ledger-communication-ledger--srpf).

### 4.6. Elder Support & Mobile-First Doctrine

Học thuyết **ACXD** (Adaptive Client Experience Doctrine) gộp hai nguyên tắc: **Elder-First UX** — giao diện dễ tiếp cận cho người cao tuổi nhờ tương tác tự nhiên, ủy quyền tin cậy và chống thao tác sai — và **Mobile-First** — mặc định tối ưu dữ liệu và trải nghiệm cho thiết bị di động (`Architecture docs/SERIE-B/Serie B - [VOL I - 02] BUSINESS DOCTRINE BLUEPRINT (REVISED V2.1).md` Mục 9). SRPF biến Elder Support thành bất biến bắt buộc cho UI của mọi tiến trình thuộc SRPF, gồm chữ lớn, tương phản cao, nút lớn và khả năng đọc to hướng dẫn, cảnh báo, lỗi (`Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` Mục 4 bất biến 9, Mục 9.5). AI hỗ trợ bằng giọng nói chỉ đưa ra đề xuất; con người vẫn quyết định (`Architecture docs/SERIE-B/[VOL II - 08] AI & ELDER SUPPORT DOMAIN SPECIFICATION (REVISED V3.1).md` Mục 1, Mục 7).

Trong NOP, `NOP/NOP-UXD-001_UI_UX_Standard_and_Wireframes_v3.1_FINAL_FROZEN.md` quy định màn hình cơ sở 360px một cột, chữ body 17px, nút ≥ 52px, nghe hướng dẫn / nghe lại dữ liệu đã nhập và cấm Toast tự tắt. Trong MFO, `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-SCREEN-DESIGN-V2.3.md` và `BFA/MFO/MFO-FE-DOCTRINE-2.1-20261012.docx` quy định một cột, Card gập/mở, nút nghe và ngôn ngữ đời thường. Elder Support là hỗ trợ trợ năng, khác với vai trò thẩm định **Elder / ELDER** ở Cửa 1 của MFO. Các nguồn còn khác nhau về một số kích thước và cách hiển thị cảnh báo. Chi tiết và danh mục kiểm tra FE cho Bước 2: [07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md Mục 3.4](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md).

## 5. Các khối kiến trúc của NOMP

```mermaid
flowchart LR
    subgraph FTD ["Family Tree Doctrine (TFD Core / FTDI 1.0.5)"]
        CORE[(Cây Chính: members + parentages<br/>Source / Citation / SelectionPolicy)]
    end
    subgraph GOV ["Governance"]
        RBAC[RBAC-ReBAC V1.3<br/>AuthorityScopeService]
        TEN[Tenant Context / ALS<br/>S0.1 Fail-Closed]
        CED[EGAL-CED v1.1.0<br/>mã lỗi + correlationId]
    end
    subgraph LED ["Ledgers — liên kết bằng correlation_id"]
        BL[(Business Process Ledger<br/>business_process_logs)]
        AL[(Audit Ledger<br/>audit_logs)]
        CL[(Communication Ledger<br/>notifications → notification_recipients<br/>→ notification_deliveries)]
    end
    LP[/auth LP/] --> NOP[NOP<br/>Pre-NOP → FTBD → PR3-Gate → Admin APPROVE]
    NOP -->|MFO_BOOTSTRAP_SEED + anchor_spec| HG{{Cửa hứng NOP → MFO<br/>resolveMfoFlowFromNop}}
    HG --> MFO[MFO 5L Pipeline<br/>Cửa 1 → Cửa 2]
    MFO --> CORE
    MFO -. cụm ANC-0 / UN_EP .-> PT[(Cụm dự bị / cụm nổi)]
    RBAC -.-> MFO
    TEN -.-> NOP
    TEN -.-> MFO
    CED -.-> NOP
    CED -.-> MFO
    NOP -.-> BL
    HG -.-> BL
    MFO -.-> BL
    NOP -.-> AL
    MFO -.-> AL
    BL --- CL
    TEN -.-> BL
    TEN -.-> CL
```

Trong sơ đồ, các sổ cái là yêu cầu quản trị chung; mức độ đặc tả của từng bước NOP/MFO và các điểm chưa quy định được nêu tại 04 Mục 7.3.

## 6. Thuật ngữ chính

| Thuật ngữ | Nghĩa | Nguồn |
| :--- | :--- | :--- |
| NOP | New Onboarding Process — tiến trình gia nhập mới | `NOP-BPA-001` |
| MFO | My Family Organization (BPMN 1.7) / My Family Office (RP-OP baseline) — phân hệ phả đồ sau khi là thành viên | `PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7`; `AMEND-RP-OP-2026-03-BASELINE` |
| 5L | Cửa sổ 5 đời `Line 0` → `Line 4` của một lô trình duyệt | BPMN 1.7 |
| SPAF v2.0-NOP | Standard Person Application Form — hồ sơ NOP lưu trong `onboarding_cases` | `NOP-DA-001` |
| SPF | Standard Person Form — khuôn mẫu nguyên tử 12 trường | `NOP-DA-001` |
| ESAP | Extended Standard Member Form — 15 trường hồ sơ tờ khai Cửa 2 | `AMEND-MFO-2026-04` |
| SMP | Hồ sơ người trong staging Cửa 2 (`smp_staging_data`) | `MFO-CORE-2.0-AMENDMENT4` |
| `MFO_BOOTSTRAP_SEED` | Gói hạt giống NOP xuất khi APPROVE, chứa `prefilled_family_spf` | `NOP-DA-001` Mục 2 |
| `rap_seed` | Hạt giống RP/OP cũ tại `onboarding_cases.metadata.rap_seed` | `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1` |
| ANC-0..4, ANC-ROOT | Cấp điểm neo do NOP phân loại | `NOP-BPA-001`; `NOP-DA-001`; handoff V1.2 |
| CTX-01..06 | Ngữ cảnh nghiệp vụ NOP | `NOP-DA-001`; báo cáo kiểm toán NOP |
| `mfo_flow_id` | Mã luồng MFO được cửa hứng kích hoạt và lưu bền vững | handoff V1.2 |
| `lotMode` / `lot_mode` | ANCHORED / UNANCHORED / CLAN_SETUP | Unified 5L V3.2 |
| EP / UN_EP | Entry Point trên Cây Chính / cụm chưa rõ điểm nối | E2E SPEC V2.3; FTDI 1.0.5 |
| MX | Người được ủy quyền không chức danh | RBAC V1.3 |
| Cửa 1 / Cửa 2 | Gate 1 thẩm định khung ý đồ / Gate 2 duyệt chi tiết và ghi sổ | BPMN 1.7 |
| Multi-Home | Mô hình một tài khoản `users` liên kết nhiều dòng họ qua `user_member_links`, chuyển ngữ cảnh bằng `activeTenantId` | `AMEND-RP-OP-2026-02`; `NOP-DA-001` (`CTX-04`) |
| Business Ledger | Sổ cái nghiệp vụ: `business_process_logs` ghi quá trình thực thi; đi kèm Audit Ledger `audit_logs` ghi dữ liệu trước/sau | `EGAL-25 Prisma Usage Doctrine` Mục VII–VIII; SRPF Mục 2 |
| Communication Ledger | Sổ ghi nhận và điều phối thông báo gắn với `correlation_id`: `notifications`, `notification_recipients`, `notification_deliveries` | `EGAL-25 Prisma Usage Doctrine` Mục IX; SRPF Mục 2, 9.4 |
| Elder Support / Elder-First UX | Hỗ trợ trợ năng cho người dùng, nhất là người cao tuổi: chữ lớn, tương phản cao, nút lớn, ngôn ngữ dễ hiểu và hỗ trợ giọng nói; không đồng nghĩa với vai trò thẩm định Elder / ELDER ở Cửa 1 MFO | ACXD Mục 9; SRPF Mục 4 bất biến 9, Mục 9.5; NOMP-07 Mục 3.4 |
| Mobile-First | Thiết kế giao diện cho điện thoại trước (mặc định một cột) rồi mở rộng cho màn hình lớn, đồng thời giữ dữ liệu gửi xuống di động tinh gọn | ACXD Mục 9; NOP-UXD-001 Mục 1; MFO Screen Design V2.3 Mục 3; LEVEL D2; NOMP-07 Mục 3.4 |

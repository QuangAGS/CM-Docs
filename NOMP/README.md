# NOMP — Bộ tài liệu hợp nhất NOP + MFO Process

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã bộ tài liệu** | `NOMP` (NOP + MFO Process) |
| **Phiên bản** | 1.0.0 — Bước 1 của Whole Review NOP-MFO |
| **Ngày lập** | 2026-12-29 (+07:00) |
| **Nguồn** | `QuangAGS/CM-Docs`, nhánh `main`, commit `b605160` ("WHOLE REVIEW") |
| **Trạng thái** | Tổng hợp / đối chiếu tài liệu. **Không** sửa, **không** thay thế bất kỳ tài liệu nguồn nào (QX Q2 — bảo toàn tài liệu gốc). |
| **Phạm vi** | Chỉ rà soát tài liệu. Việc đối chiếu code BE & FE thuộc Bước 2 (Gaps Analysis Report + Implementation Plan). |

> **Nguyên tắc biên soạn:** Mọi quy tắc, mã lỗi, bảng ánh xạ, trạng thái và tên file trong bộ NOMP đều trích từ tài liệu nguồn có đường dẫn cụ thể. Khi tài liệu nguồn thiếu hoặc mâu thuẫn, NOMP **không tự chọn** một phương án mà ghi nhận thành Gap / Discontinuity trong [`06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md`](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md).

---

## 1. Bản đồ tài liệu

| # | File | Nội dung | Dành cho |
| :---: | :--- | :--- | :--- |
| 0 | [`README.md`](./README.md) | Chỉ mục, hướng dẫn đọc, bảng truy vết nguồn | Mọi người đọc |
| ★ | [`NOMP-MASTER.md`](./NOMP-MASTER.md) | **Tài liệu tổng hợp chính**, đọc độc lập được, tổng hợp cả 7 mô-đun | Kiến trúc sư, người review Bước 2 |
| 1 | [`01-VISION-AND-DOCTRINE.md`](./01-VISION-AND-DOCTRINE.md) | Tổng quan kiến trúc, Vision, bối cảnh NOP thay RP/OP, vị trí NOMP trong Family Tree Doctrine, Multi-Home, Ledgers, Elder Support & Mobile-First | Kiến trúc sư, BA |
| 2 | [`02-END-TO-END-BUSINESS-PROCESS.md`](./02-END-TO-END-BUSINESS-PROCESS.md) | Business Process tổng thể NOP → Cửa hứng → MFO 5L → Cửa 1 → Cửa 2 → Cây Chính / Cụm Dự bị (kèm Mermaid) | BA, BE, FE, QA |
| 3 | [`03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md`](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md) | Ma trận ANC-0..4 + ANC-ROOT, alias, CTX, `mfo_flow_id`, `lotMode`, `anchorRelationType`, `requireAnchorAtGate2`, SPAF, Root Line 0 / `granted_generation` | BE, FE, QA |
| 4 | [`04-GOVERNANCE-INVARIANTS.md`](./04-GOVERNANCE-INVARIANTS.md) | Dual-gate, Fail-Closed, tenant isolation S0.1, mã lỗi SSOT, Idempotency, Persistence, Business Ledger / Communication Ledger / SRPF | BE, QA |
| 5 | [`05-FROZEN-AMENDMENTS-REGISTRY.md`](./05-FROZEN-AMENDMENTS-REGISTRY.md) | Sổ đăng ký amendment liên quan NOP, MFO, Handoff, Governance, Tenant | Kiến trúc sư, người quản trị baseline |
| 6 | [`06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md`](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md) | Gap / xung đột / điểm chưa liền mạch phát hiện từ tài liệu — đầu vào Bước 2 | Người review code BE & FE |
| 7 | [`07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md`](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md) | BPM chi tiết: máy trạng thái NOP / MFO (kể cả vòng lặp trình ↔ trả lại ↔ duyệt lại), mô hình dữ liệu lịch sử (bút phê theo mục, Process Log, phiên bản hồ sơ), yêu cầu UI/UX theo vai trò, Elder Support & Mobile-First (Mục 3.4), Fail-Closed khi thiếu lịch sử hoặc thiếu phản hồi theo mục | BA, BE, FE, QA, người review Bước 2 |
| R1 | [`REPORTS/STEP2-GAPS-ANALYSIS-REPORT.md`](./REPORTS/STEP2-GAPS-ANALYSIS-REPORT.md) | **Bước 2 — Gaps Analysis Report:** Kiểm toán mã nguồn BE & FE của `cmcodes` (`main` @ `94079c1`) đối chiếu với Baseline NOMP (`G-01`, `G-02`, `G-03`, `G-12`, S0.1, Multi-Home, SRPF, Ledgers, Elder/Mobile-First) — 22 Gap (10 Cao, 8 Trung bình, 4 Thấp) | Kiến trúc sư, BE, FE, QA |
| R2 | [`REPORTS/STEP2-IMPLEMENTATION-PLAN.md`](./REPORTS/STEP2-IMPLEMENTATION-PLAN.md) | **Bước 2 — Implementation Plan:** Lộ trình khắc phục 4 Pha (Phase 0 P0 → Phase 3 P3) kèm file mục tiêu, tiêu chí nghiệm thu và kiểm thử hồi quy | Tech Lead, BE, FE, QA |
| R3 | [`REPORTS/STEP2-IMPLEMENTATION-REVIEW-REPORT.md`](./REPORTS/STEP2-IMPLEMENTATION-REVIEW-REPORT.md) | **Bước 2 — Implementation Review Report:** Rà soát lại việc triển khai trên `cmcodes` (`main` @ `c0aa98b`) theo 22 Gap — hoàn thành ~35%, chưa sẵn sàng deploy | Tech Lead, BE, FE, QA |

## 2. Hướng dẫn đọc

- **Đọc nhanh:** chỉ cần [`NOMP-MASTER.md`](./NOMP-MASTER.md).
- **Chuẩn bị Bước 2 (review code BE & FE):** đọc [`03`](./03-ANCHOR-LEVELS-AND-FLOW-MAPPING.md) → [`04`](./04-GOVERNANCE-INVARIANTS.md) → [`06`](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md). Mỗi gap trong 06 có cột "Điểm cần kiểm tra ở Bước 2". Sau đó đọc [`07`](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md) để đối chiếu máy trạng thái, lịch sử bút phê, phản hồi theo mục của EU và dữ liệu quá khứ trên UI Admin; Mục 5.3 của 07 có danh mục kiểm tra riêng.
- **Quản trị baseline / amendment:** đọc [`05`](./05-FROZEN-AMENDMENTS-REGISTRY.md).

## 3. Quy ước

- Tên tài liệu, mã amendment, mã lỗi, tên trường, tên trạng thái được giữ **nguyên văn** như trong nguồn (ví dụ `INVALID_NOP_ANCHOR_LEVEL`, `GRANTED_GENERATION_REQUIRED`, `mfo_flow_id`, `UNANCHORED_5L`).
- Đường dẫn file là đường dẫn tương đối từ gốc repo `CM-Docs`.
- "Cửa hứng" = handoff gate NOP → MFO theo `AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen` V1.2.
- "Cửa 1" / "Cửa 2" = Gate 1 / Gate 2 của MFO (dual-gate). Không nhầm với "cửa hứng".

---

## 4. Bảng truy vết nguồn (Source Traceability)

Cột "Commit" là commit gần nhất chạm vào file trên `main` tại thời điểm lập NOMP.

### 4.1. NOP — New Onboarding Process (`NOP/`)

| Tài liệu nguồn | Phiên bản / Trạng thái (theo nội dung) | Commit | Mức độ sử dụng |
| :--- | :--- | :--- | :--- |
| `NOP/NOP-BPA-001_Business_Process_Architecture_v3.1_FINAL_FROZEN.md` (+ `.docx`) | v3.1.0-FINAL-FROZEN, 14/12/2026 | `05b1a66` | SSOT nghiệp vụ NOP: INV-NOP-01..06, LP/PR1–PR4, bảng ANC-0..4 |
| `NOP/NOP-DA-001_Technical_Design_Architecture_v3.1_FINAL_FROZEN.md` (+ `.docx`) | v3.1.0-FINAL-FROZEN, 14/12/2026 | `05b1a66` | SSOT dữ liệu: SPF 12 trường, SPAF v2.0-NOP, `anchor_spec`, transaction APPROVE, `MFO_BOOTSTRAP_SEED` |
| `NOP/NOP-UXD-001_UI_UX_Standard_and_Wireframes_v3.1_FINAL_FROZEN.md` (+ `.docx`) | v3.1.0-FINAL-FROZEN | `05b1a66` | UI/UX Elder-First & Mobile-First (360px), design tokens, TTS, từ điển EGAL-CED |
| `NOP/NOP-IP-001_Implementation_and_Migration_Plan_v3.1_FINAL_FROZEN.md` (+ `.docx`) | v3.1.0-FINAL-FROZEN | `05b1a66` | 5 slice, UAT-01..12, gỡ dead-code RP/OP |
| `NOP/NOP-HANDOVER-001_Implementation_Ready_v3.1.md` (+ `.docx`) | v3.1.0 | `05b1a66` | 12 chốt kiến trúc (chỉ liệt kê 8 mục — xem Gap G-22), 5 slice |
| `NOP/NOP-AMEND-001_v3.1.1_Deferred_Verification_and_Single_SPAF.md` | v3.1.1-AMENDED | `05b1a66` | Lịch sử (bị v3.1.2 thay thế) |
| `NOP/NOP-AMEND-001_v3.1.2_Deferred_Verification_and_Single_SPAF.md` | v3.1.2-AMENDED | `05b1a66` | Lịch sử (được chuẩn hóa ở v3.1.3) |
| `NOP/NOP-AMEND-001_v3.1.3_Deferred_Verification_and_Single_SPAF.md` | v3.1.3-AMENDED | `05b1a66` | 3 nhánh đầu vào, PR3-Gate, DELTA-01..04 |
| `NOP/NOP-AMEND-002_v3.1.4_Zero_Guest_DB_Search_and_Admin_SideBySide_Verification.md` | v3.1.4-AMENDED, 16/12/2026 | `05b1a66` | INV-NOP-07, DELTA-05..09, hạ cấp về ANC-0 |
| `NOP/NOP-AMEND-003 v3.1.6-FINAL.md` | v3.1.6-FINAL, 22/12/2026 | `05b1a66` | NEEDS_REVISION 72h, `revision_history[]`, DELTA-10..14 |
| `NOP/NOP_Amendment_DEDUP-Final.md` | v1.5 | `05b1a66` | DEDUP vs ANCHOR, Soft Merge, Unmerge, unlink-user |
| `NOP/NOP-PATCH-PLAN - DEDUP-Final.md` | v1.5 FINAL | `05b1a66` | Kế hoạch patch DEDUP |
| `NOP/NOP-UXD-001_Interactive_Wireframe_Prototype_v2.4.html` | Prototype v2.4 (NOP-AMEND-001 v3.1.2) | `05b1a66` | Nhận diện CTX trên UI |
| `NOP/mophong_admin_entity_resolution_entityresolutionwizard.html` | Mô phỏng | `05b1a66` | Tham khảo UI Entity Resolution |
| `NOP/Bao_Cao_Kiem_Toan_Tuan_Thu_NOP_v3.1_Verified.xlsx` | Disk snapshot 14/12/2026 | `05b1a66` | Định nghĩa CTX-01..06, ánh xạ file code NOP |

### 4.2. MFO — Member Family Onboarding / 5L Pipeline (`BFA/MFO/`)

| Tài liệu nguồn | Phiên bản / Trạng thái | Commit | Mức độ sử dụng |
| :--- | :--- | :--- | :--- |
| `BFA/MFO/AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen.md` (+ `.docx`) | V1.2, STATUS: Frozen, 2026-12-26 | `b605160` | **SSOT cửa hứng NOP → MFO**: bảng 6 ANC, alias, Fail-Closed, Idempotency, persistence |
| `BFA/MFO/AMEND-MFO-2026-04-ESAP-STAGING-SCHEMA-FINAL-FROZEN.md` (+ `.docx`) | 1.0.0, Status `FINAL-FROZENDRAFT` | `b605160` | ESAP 15 trường, Zero Re-entry NOP → Cửa 2 |
| `BFA/MFO/patch_admin_mfo_flow_policy.sh` | Script patch FE `AdminMfoPlanPage.jsx` | `b605160` | Chính sách `requiresGenConfirm` theo `mfo_flow_id` (không phải đặc tả) |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/AMEND-MFO-2026-01-UNIFIED-5L-SPEC-V3.2.md` | 3.2 FINAL FROZEN, 2026-11-29 | `0590fec` | `lot_mode`, `anchor_relation_type`, INV-01..08, API Cửa 1/Cửa 2 |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` | 1.7 FINAL FROZEN | `0590fec` | Thuật ngữ MFO, 3 chế độ khởi tạo, máy trạng thái lô 5L |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-V3.0.md` | 3.0 APPROVED FOR EXECUTION | `0590fec` | Kế hoạch Single 5L, `UNANCHORED_GRANT` |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-SCREEN-DESIGN-V2.3.md` | 2.3 FINAL FROZEN | `0590fec` | Màn hình Adaptive Two-Gate, Mobile-First, Collapsible Card, Elder Support |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1.md` | 2.1 FINAL FROZEN, 2026-12-01 | `09fa94a` | `rap_seed`, 3 chế độ sau duyệt RP/OP, Auto-Pass Gate 1 Clan-Setup |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.2.md` | 2.2.0 | `09fa94a` | Kế thừa (bị V2.3 thay thế) |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3.md` | 2.3.0-UNIFIED-E2E-FINAL, 2026-12-05 | `09fa94a` | 5 Seed Context, `provisional_trees`, trạng thái cụm dự bị |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.1-FINAL.md`, `...V2.1-WITH-GAP.md`, `...V2.2-FINAL.md` | 2.1 / 2.2 | `09fa94a` | Kế hoạch triển khai (lịch sử) |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.3-FINAL.md` | 2.3, 2026-12-05 | `09fa94a` | Maker ≠ Checker, giao dịch Cửa 2, QA-E2E-01..06 |
| `BFA/MFO/AMEND-MFO-2026-01-CANVAS-LINK-EXISTING-5.4-Final-Frozen.md` | 5.4 Final Frozen | `990baa0` | Path A / Path B (cây nhỏ `CHO_GHEP`), Pre-MFO Gate |
| `BFA/MFO/AMEND-MFO-2026-02-ENTITY-RESOLUTION-2.2-Final-Frozen.md` | 2.2 | `08a384e` | Entity Resolution, `SUPERSEDED` |
| `BFA/MFO/AMEND-MFO-2026-03-AUTOMATED-SCORING-V2.1-Final-Frozen.md` | 2.1 (tiền trạm Phase 2) | `08a384e` | Ngưỡng điểm trùng ≥ 75 / 60 |
| `BFA/MFO/BFA-MFO-Doctrine-v1.3.0.md` | 1.3.0 AMENDMENT — chờ Founder đóng băng | — | `granted_generation` do Admin chốt khi duyệt khung; "Multi-home = không làm" |
| `BFA/MFO/MFO-DOCTRINE-3.0-20261013.docx` | MFO-DOCTRINE-3.0, 13/10/2026 | — | 6 trạng thái, 3 cờ `plan_ok`/`result_submitted`/`result_ok`, mã lỗi MFO |
| `BFA/MFO/MFO-CORE-2.0-AMENDMENT4-2026-10-11 V1.1.0.docx` | 1.1.0 (bị MFO-DOCTRINE-3.0 tuyên bố thay thế) | — | SMP, `granted_generation` |
| `BFA/MFO/BFA-MFO-Lot-Ops-v1.0.md` | 1.0.0 WORKING | — | Vận hành lô, `granted_generation` |
| `Doctrines docs/MFO/AMEND-MFO-2026-02-ENTITY-RESOLUTION-2.0-Final.md`, `Doctrines docs/MFO/AMEND-MFO-2026-03-AUTOMATED-SCORING-V2.0-Final.md` | Bản cũ hơn bản trong `BFA/MFO/` | — | Đối chiếu phiên bản trùng lặp |

### 4.3. Family Tree Doctrine, Governance, RP/OP cũ

| Tài liệu nguồn | Phiên bản / Trạng thái | Mức độ sử dụng |
| :--- | :--- | :--- |
| `Doctrines docs/Family Tree Doctrine (FTD)/Standard FTD/TFD Core Framework — Bản Phê Chuẩn Chính Thức.md` | TFD-CORE-APPROVAL-1.0.0, PHÊ CHUẨN 2026-10-30 | Nguyên tắc P-01..P-09, P-14 |
| `Doctrines docs/Family Tree Doctrine (FTD)/FTDI/FTDI-PRACTICAL-SPEC-1.0.5.md` | 1.0.5, 2026-12-05 | `parentages`, Source Tier, cụm `PROVISIONAL`, Gate 2 ↔ Citation |
| `Doctrines docs/Family Tree Doctrine (FTD)/FTDI/FTDI-PRACTICAL-SPEC-1.0.4-Final.md` | 1.0.4 | Lịch sử |
| `BFA/Schema Evolution/ARCH-SPEC-RBAC-REBAC-2026-V1.3.md` | 1.3.0-SSOT-UNIFIED-FINAL, APPROVED | Phân quyền 4 tầng, `profile_edit_grants`, ràng buộc Cửa 2 với `UN_EP` |
| `Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-03-BASELINE.md` | 7.1 FROZEN | RP/OP cũ: Zero Ledger Pollution, ARCH-03, Sandbox tenant 30 ngày, `correlation_id` |
| `Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-02-Multi-Home Context Isolation.md` | V1.2, Draft — chờ đóng băng | Multi-Home, ALS |
| `Doctrines docs/Ledgers/EGAL-25 Prisma Usage Doctrine.md` | 1.0.0, 25/06/2026 | Tenant Context, `runWithTenantContext`; `correlation_id`, transaction, Business Process Ledger, Audit Ledger, Communication Ledger |
| `Doctrines docs/Ledgers/15-May-2026_EGAL_Architecture_Bible.md` | EGAL-6.5 UAT PASS (bản gộp nhiều phần) | Bối cảnh lịch sử EGAL, nguyên tắc Q1; không định nghĩa các sổ cái |
| `Doctrines docs/Ledgers/3-Jun-2026 01_EGAL_25.x_Communication_Architecture_EN.md` (+ `.pdf`) | ADR, 03/06/2026 | Unified Communication Layer, Notification Orchestrator, mô hình Notification / Recipient / Delivery |
| `Doctrines docs/Ledgers/7-Jun-2026 05_EGAL_25.x -Architecture Pivot .md` | Post Phase 6.1; Appendix A đóng băng Q1–Q42 | System-Owned Communication First, tách kênh chính thức và cộng đồng xã hội, Silent Business Emit |
| `Doctrines docs/Ledgers/7-Jun-2026 EGAL-25.x - Phase 6B.md` | 25.x.P6B-FINAL, APPROVED DOCTRINE | Silent emit, tách Communication khỏi Security |
| `Doctrines docs/Onboarding/24-jun-2026 EGAL-25.x Onboarding Process Doctrine.md` | 1.0.0, 24/06/2026 | Onboarding cũ (trước NOP): process types, notification events, transaction và correlation của onboarding |
| `Doctrines docs/Onboarding/HandOff-C6-OP-SRPF-Move-Correlation v1.0.0-FINAL.md` | 1.0.0-FINAL, 2026-08-15 | Tách C-root (hồ sơ) và C-action (hành động) |
| `Doctrines docs/POST OP/BFA-Post-OP-myClan-v2.2.2-Amendment.md` | v2.2.2 DRAFT-2, 2026-09-01 | Một cửa ghi BL, một cửa CL; chế độ CL `NONE` / `SILENT` / `DELIVER` |
| `BFA/MFO/HandOver-BFA-222-B3-A01-BL-2026-09-01.md` | 1.0.0, 2026-09-01 | `writeBpl` bắt buộc `tx`, lỗi ghi BL làm fail command; A01 có CL = NONE |
| `BFA/MFO/MFO Core Lifecycle 2.0.md` | 2.0, đã duyệt, 2026-10-09 | BPL append-only, `audit_logs` và Communication Hook của MFO Cửa 1 / Cửa 2 |
| `Architecture docs/SERIE-B/Serie B - [VOL I - 02] BUSINESS DOCTRINE BLUEPRINT (REVISED V2.1).md` | V2.1 Baseline Approved | Nguyên tắc 7 Business Ledger Doctrine, nguyên tắc 8 Communication Doctrine, Mục 9 ACXD (Elder-First, Mobile-First) |
| `Architecture docs/SERIE-B/[VOL II - 06] FINANCIAL & GOVERNANCE LEDGER DOMAIN SPECIFICATION (REVISED V2.1).md` | V2.1 Baseline Approved | Financial, Governance, Ritual, Audit Ledger; append-only, hash chain |
| `Architecture docs/SERIE-B/[VOL II - 07] COMMUNICATION & HONOR DOMAIN SPECIFICATION (REVISED V2.1).md` | V2.1 Baseline Approved | Vòng đời thông điệp, Deduplication Key, Outbox, Channel Adapters |
| `Doctrines docs/Onboarding/HandOver-Post-OP-A01-2026-08-28.md` | — | Quy tắc S0.1 (STRICT thiếu ALS → throw) |
| `Doctrines docs/Centralized Error Doctrine/EGAL-CED_Centralized_Error_Doctrine_v1.1.0.docx` | v1.1.0 FROZEN | `correlationId` bắt buộc, mã lỗi ổn định |
| `Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` | 1.0.0 | Khung vòng revision, Correlation, Business Ledger |
| `Architecture docs/SERIE-B/Serie B - [VOL I - 01] Product Vision Blueprint V3.md` | V3.0 Baseline Approved | Elder Support: giao diện đơn giản hóa, ưu tiên giọng nói, KPI tiếp cận |
| `Architecture docs/SERIE-B/Serie B - [VOL I - 03] PRODUCT ARCHITECTURE BLUEPRINT (REVISED V2.1).md` | V2.1 Baseline Approved | Draft / Resume Workflow, Trusted Delegate, phân trang Cursor và giới hạn payload di động |
| `Architecture docs/SERIE-B/[VOL II - 08] AI & ELDER SUPPORT DOMAIN SPECIFICATION (REVISED V3.1).md` | V3.1 Baseline Approved | AI & Elder Support: Voice-First, Accessibility, AI Proposal, giới hạn payload di động |
| `Architecture docs/SERIE-B/[VOL II - 09] SECURITY & TRUST DOMAIN SPECIFICATION (REVISED V4.1).md` | V4.1 Baseline Approved | DelegateMapping: ủy quyền thao tác thay người cao tuổi |
| `Architecture docs/SERIE-B/LEVEL C: ARCHITECTURE REALIZATION SPECIFICATION (FROZEN VERSION V3.0).md` | V3.0 Frozen Baseline Approved | AccessibilityProfile, máy trạng thái Pure UX cho giao diện người cao tuổi |
| `Architecture docs/SERIE-B/LEVEL D2: FRONTEND PLATFORM MAPPING SPECIFICATION (VERSION V2.0).md` | V2.0 Frozen Baseline Approved | Frontend: Elder Error UX, design tokens ELDER_ACXD, offline sync, giới hạn hiệu năng |
| `BFA/MFO/MFO-FE-DOCTRINE-2.0-20261012.docx` | 2.0, 12/10/2026 | Chi tiết MFO frontend: nhãn, Active Form, lịch sử Mobile-First |
| `BFA/MFO/MFO-FE-DOCTRINE-2.1-20261012.docx` | 2.1, 12/10/2026 | MFO frontend: Mobile-first, Elder support, alarm, ngôn ngữ người dùng |
| `BFA/MFO/MFO-FE-PATCH-PLAN-2.1.1-20261012.docx` | 2.1.1, 12/10/2026 | Kế hoạch vá MFO frontend và tiêu chí QA |
| `BFA/MFO/PLAN-MFO-2026-SCREEN-DESIGNV-2.0-Final-frozen.md` | 2.0 FINAL FROZEN, 26/11/2026 | Bản trước của Screen Design V2.3: Thumb-Zone Action Bar, Collapsible Card, No Toast |
| `BFA/MFO/MFO-amendment-khai-ho-2026-10-04.docx` | Amendment R2, 04/10/2026 | Khai hộ nhiều người trên cùng DRAFT, khóa lạc quan |
| `BFA/MFO/HandOver-MFO-W0-W3-B1-2026-09-24.md` | Handover 24/09/2026 | Đối chiếu lựa chọn thư viện đồ họa MFO và thông báo lỗi cho Elder |
| `BFA/Reviews/HUONG-DAN-CHON-THU-VIEN-FE-MFO-MOBILE-FIRST-v1.0.0.docx` | 1.0.0, 01/10/2026, khuyến nghị kiến trúc | Bố cục Mobile-First cho cây MFO 5L, Tabs View đa hôn phối |
| `BFA/Reviews/KẾT LUẬN LỰA CHỌN CÔNG CỤ & THƯ VIỆN FRONTEND CHO CANVAS MFO 5L MOBILE-FIRST.docx` | 1.1.0-COMPLETE-5L-CANVAS, 01/10/2026, Approved Architecture Spec | Lựa chọn công cụ canvas MFO 5L Mobile-First |
| `BFA/Reviews/Báo Cáo Đánh Giá Chất Lượng 10 File Frontend MFO Thực Tế.md` | Báo cáo đánh giá | Hiện trạng frontend MFO tại thời điểm đánh giá: DOM HTML/Tailwind, Elder Doctrine |
| `Doctrines docs/Mobile Tools/TÀI LIỆU KỸ THUẬT TƯƠNG TÁC TRÊN MOBILE (FULLSTACK).md` | 22/09/2026 | Tương tác cây gia phả trên mobile: Bottom Sheet, vùng chạm, Focus & Context Zoom |
| `Doctrines docs/Onboarding/FE-OP-MEMBER_PROMOTE-2026-08-16.md` | Approved direction, 16/08/2026 | Tiến trình cũ: 4 thành phần Elder Support, Mobile-first |
| `Doctrines docs/Onboarding/New RP&OP/implementation_plan_phase2_fe_FROZEN.md` | FROZEN / APPROVED FOR EXECUTION, 22/11/2026 | Tiến trình cũ: Mobile-First 375px, Elder Support, PersistentMessageBanner |

### 4.4. Phạm vi kiểm kê

- Đã liệt kê toàn bộ 457 file được theo dõi trong repo (kể cả `.docx`, `.pdf`, `.zip`, `.html`, `.xlsx`).
- Đã tìm toàn văn các từ khóa `NOP`, `ANC-0..4`, `ANC-ROOT`, `New Onboarding`, `S0.1`, `Fail-Closed`, `idempot`, `granted_generation`, `mfo_flow_id`, `lot_mode` trên mọi file `.md` và trên bản trích xuất văn bản của mọi file `.docx`.
- Các file `.docx` có bản `.md` đi kèm đã được đối chiếu: nội dung `AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen`, `AMEND-MFO-2026-04-ESAP-STAGING-SCHEMA-FINAL-FROZEN`, `NOP-BPA-001`, `NOP-DA-001` khớp giữa `.md` và `.docx` (chỉ khác ký tự định dạng).
- Các file `.docx` không có bản `.md` trong `BFA/MFO/` (ví dụ `MFO-DOCTRINE-3.0-20261013.docx`, `MFO-CORE-2.0-AMENDMENT2..5`) đã được trích xuất văn bản để đọc.
- Không có tài liệu nào trong repo dùng ký hiệu "NP&OP"; tài liệu dùng "RP/OP" (Register Process / Onboarding Process) hoặc "RP&OP". Xem Gap G-20.

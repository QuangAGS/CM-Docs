# STEP 2 — GAPS ANALYSIS REPORT (BE & FE CODE REVIEW vs. NOMP BASELINE)

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Repo mã nguồn kiểm toán** | `https://github.com/QuangAGS/cmcodes` (nhánh `main`) |
| **Commit SHA mã nguồn (audited)** | `94079c1` (`94079c1907e80dfa6585f741fbc945ce6882f7e2`, `2026-12-29 11:37:42 +0700`, `WHOLE REVIEW`) |
| **Baseline đối chiếu** | `CM-Docs/NOMP/` @ `6345d57` (`docs(nomp): record Hybrid baseline decisions for G-01, G-02, G-03, G-12`) |
| **Ngày lập báo cáo** | 2026-12-29 (+07:00) |
| **Phương thức** | Kiểm toán chỉ đọc (Read-only Audit) toàn bộ Backend (`Backend/src/`, `Backend/prisma/schema.prisma`) và Frontend (`frontend/src/`); **không sửa mã nguồn `cmcodes`** |

---

## 1. Tóm tắt điều hành (Executive Summary)

### 1.1. Tổng hợp số lượng Gap theo mức độ

| Mức độ | Số lượng | Tỷ trọng | Trọng tâm chính |
| :--- | :---: | :---: | :--- |
| **Cao (Blocker / P0–P1)** | **10** | 45.5% | Đảo nhãn ANC-2/3 ở FE (`G-01`), đứt gãy luồng duyệt NOP → Handoff (`G-02`, không lưu `mfo_flow_id`), hồi quy Cửa 2 chặn `UNANCHORED_5L` (`G-03`), mất ALS Tenant Context ở `provisional-trees` (S0.1), thiếu Heavy-Write Guard Multi-Home, thiếu Fail-Closed phản hồi từng mục, đứt gãy Communication Ledger |
| **Trung bình (P1–P2)** | **8** | 36.4% | Fallback `granted_generation = 1`, `CLAN_SETUP` auto-pass Cửa 1, thiếu worker SLA 72h `SOFT_REJECTED`, EU NOP không thấy lịch sử các vòng trước, lệch quyền Elder tại Cửa 1, `provisional_trees` thiếu `NEEDS_REVISION`, tái dùng `correlation_id` trên BPL, vi phạm Elder/Mobile-First ở một số modal MFO |
| **Thấp (P3 / Hygiene)** | **4** | 18.2% | 414 file `.bak_*` commit trên `main`, xóa 2 bộ test hồi quy quan trọng, còn sót `console.info('[GATE2_DEBUG]')`, lệch enum `child_type` (`BIOLOGICAL` vs `CON_DE`) |
| **Tổng cộng** | **22** | **100%** | — |

### 1.2. Hiện trạng 4 quyết định Hybrid Baseline trong mã nguồn `94079c1`

| Mã Baseline | Nội dung đã chốt | Hiện trạng trong code `cmcodes` @ `94079c1` | Trạng thái | Gap liên quan |
| :---: | :--- | :--- | :---: | :--- |
| **G-01** | `ANC-2 = SPOUSE_ANCHOR`, `ANC-3 = PARENT_ANCHOR` | BE (`mfo.payload.js:324-334`) **ĐÚNG**; FE (`FtbdAccordionBoard.jsx:389-400`, `UserApprovalForm.jsx:633-634`) **SAI** (đảo theo `DELTA-06`: `ANC-2 = CHA/ME`, `ANC-3 = VO_CHONG`) | **LỆCH (CAO)** | `CODE-GAP-01` |
| **G-02** | `DOWNGRADE_TO_ANC0` bắt buộc ghi đè cả `anchor_level` lẫn `anchor_type = 'ANC-0'` | FE (`UserApprovalForm.jsx:1220,1654`) gửi `anchorResolutionStatus: 'DOWNGRADED_TO_ANC0'`, nhưng BE duyệt thật (`auth.controller.js:633`, `auth.service.js:3115`, `membership.service.js:789`) **bỏ qua hoàn toàn**, không ghi đè trường nào | **CHƯA ĐẠT (CAO)** | `CODE-GAP-02` |
| **G-03** | `UNANCHORED_5L` (`ANC-0`) không bắt buộc `resolvedAnchorMemberId` tại Cửa 2 | `mfo.service.js:2671-2693`, `mfo.gate2.js:423-496` và `AdminMfoPlanPage.jsx:349-350` đã hỗ trợ, nhưng `mfoResultProcess.definition.js:104-110` **bị revert trong `0c55257..94079c1`** nên SRPF vẫn chặn Cửa 2; đồng thời luồng duyệt thật không lưu `mfo_flow_id` | **HỒI QUY (CAO)** | `CODE-GAP-03`, `CODE-GAP-02` |
| **G-12** | 6 trạng thái (`DRAFT`, `PENDING`, `UNDER_REVIEW`, `NEEDS_REVISION`, `APPROVED`, `REJECTED`) + 3 cờ (`plan_ok`, `result_submitted`, `result_ok`) | `mfo.service.js` (`:1118-1120,1512-1514,2052-2054`) và SRPF (`states.js`) **KHỚP** chuẩn 6 trạng thái + 3 cờ. Còn thiếu `NEEDS_REVISION` ở `provisional_trees` và lệch guard vai trò Elder | **ĐẠT CỐT LÕI** *(còn gap phụ)* | `CODE-GAP-15`, `CODE-GAP-16` |

### 1.3. Phát hiện kiến trúc nghiêm trọng nhất
1. **`nopHandoff.service.js` đang là dead-code ở production:** Toàn bộ logic `AMEND-MFO-2026-02` V1.2 (gọi `resolveMfoFlowFromNop`, lưu bền vững `mfo_flow_id` và `MFO_BOOTSTRAP_SEED`) nằm trong `Backend/src/modules/onboarding/nopHandoff.service.js`, nhưng không có route/controller/service production nào gọi nó (chỉ có file test `nop-slice2-integration.test.js:30`). Luồng duyệt thực tế đi qua `auth.controller.js` → `auth.service.js` / `membership.service.js`, vẫn dùng cơ chế cũ `rap_seed` + `setUnanchoredGrant`.
2. **Hồi quy trực tiếp từ cụm commit `f6f43a0..94079c1`:** Xóa middleware ALS/JWT `req.tenantId` khỏi `provisional-tree.routes.js`, gỡ `withActiveTenantContext` khỏi `authority-scope.service.js`, revert ngoại lệ `UNANCHORED_5L` trong `mfoResultProcess.definition.js`, xóa 2 file test hồi quy (692 dòng test) và commit thêm hàng chục file `.bak_*`.

---

## 2. Bảng tổng hợp toàn bộ 22 Gap

| Mã Gap | Nhóm | Mức độ | NOMP Gap / Chuẩn | Tóm tắt ngắn | File chính liên quan |
| :---: | :--- | :---: | :--- | :--- | :--- |
| **CODE-GAP-01** | 1. NOP→MFO & ANC | **Cao** | `G-01` (Baseline) | FE đảo `ANC-2` (Cha/Mẹ) ↔ `ANC-3` (Vợ/Chồng), ngược BE & Baseline | `FtbdAccordionBoard.jsx`, `UserApprovalForm.jsx`, `mfo.payload.js` |
| **CODE-GAP-02** | 1. NOP→MFO & ANC | **Cao** | `G-02`, `G-07`, `G-08` | Luồng duyệt thật (`auth.service`, `membership.service`) không gọi `nopHandoff`, không lưu `mfo_flow_id`, bỏ qua `DOWNGRADED_TO_ANC0` | `auth.controller.js`, `auth.service.js`, `membership.service.js`, `nopHandoff.service.js` |
| **CODE-GAP-03** | 1. NOP→MFO & ANC | **Cao** | `G-03` (Baseline) | Regression: `mfoResultProcess.definition.js` chặn `UNANCHORED_5L` thiếu `resolvedAnchorMemberId` ở Cửa 2 | `mfoResultProcess.definition.js` |
| **CODE-GAP-04** | 2. Persistence & Fail-Closed | **Cao** | `G-29` | Mặc định ngầm `anchor_type = 'ANC-0'` phá vỡ Fail-Closed `INVALID_NOP_ANCHOR_LEVEL` | `nopHandoff.service.js`, `spafMapper.service.js`, `legacyToSpafAdapter.js` |
| **CODE-GAP-05** | 3. Tenant / ALS / Multi-Home | **Cao** | `G-21` (S0.1) | Regression: mất `runWithTenantContext` ở `provisional-tree.routes.js` & `authority-scope.service.js`; controller bỏ qua `activeTenantId` | `provisional-tree.routes.js`, `provisional-tree.controller.js`, `authority-scope.service.js` |
| **CODE-GAP-06** | 3. Tenant / ALS / Multi-Home | **Cao** | S0.1 & Multi-Home | `mfo.controller.js` lấy `req.query.tenant_id` trước JWT và nhiều controller ưu tiên legacy `req.user.tenant_id` trước `activeTenantId` | `mfo.controller.js`, `mfo.ledger.js`, `member.controller.js`, `entity-resolution.controller.js` |
| **CODE-GAP-07** | 3. Tenant / ALS / Multi-Home | **Cao** | Multi-Home (`04` Mục 6) | Thiếu hoàn toàn Heavy-Write Guard (`X-Active-Tenant-Id`) ở cả BE và FE | Toàn bộ BE middlewares & FE `apiClient` |
| **CODE-GAP-08** | 4. BPM / SRPF / History | **Cao** | `NOMP/07` Fail-Closed | NOP trả lại không bắt buộc `sectionNotes` (bỏ qua ghi `revision_history`); EU nộp lại không bắt buộc `guest_section_replies` theo mục | `auth.controller.js`, `auth.service.js`, `FtbdAccordionBoard.jsx` |
| **CODE-GAP-09** | 4. BPM / SRPF / History | **Cao** | `NOMP/07` Mục 2–4 | MFO không có trường phản hồi theo từng mục của EU; Cửa 2 trả lại chỉ gửi `reason` chung (không có `review_scs`); thiếu guard `RETURN_FOR_REVISION` | `mfo.history.js`, `mfoPlanProcess.definition.js`, `AdminMfoPlanPage.jsx` |
| **CODE-GAP-10** | 6. Ledgers | **Cao** | `LC-04..09`, SRPF #3 | `CommunicationHook` bỏ rơi `MFO_RESULT_RETURN_FOR_REVISION`, map nhầm `MFO_PLAN_RETURN_FOR_REVISION`; NOP/Membership ghi thẳng `notifications` bỏ qua Orchestrator | `CommunicationHook.js`, `auth.service.js`, `membership.service.js`, `onboardingApprovalGuard.service.js` |
| **CODE-GAP-11** | 1. NOP→MFO & ANC | **Trung bình** | `G-06` | `granted_generation` chưa nối từ NOP Handoff; `mfo.gate2.js` còn fallback `|| 1` / `?? 1` ở một số nhánh | `mfo.gate2.js`, `mfo.service.js`, `nopHandoff.service.js` |
| **CODE-GAP-12** | 1. NOP→MFO & ANC | **Trung bình** | `G-11` | `CLAN_SETUP` tự động vượt Cửa 1 (`plan_ok = true` ngay khi `SUBMIT`) | `mfoPlanProcess.definition.js` |
| **CODE-GAP-13** | 4. BPM / SRPF / History | **Trung bình** | `NOMP/07` Mục 1.2 | Ghi `revision_deadline_at` (+72h) nhưng không có worker/job chuyển `SOFT_REJECTED` khi quá hạn | `auth.service.js`, `Backend/src/jobs/` |
| **CODE-GAP-14** | 5. UI/UX | **Trung bình** | `NOMP/07` Mục 3 | EU NOP chỉ thấy `revision_section_notes` vòng mới nhất, không thấy đầy đủ `revision_history[]` các vòng trước | `NopOnboardingPage.jsx`, `FtbdAccordionBoard.jsx` |
| **CODE-GAP-15** | 4. BPM / SRPF / History | **Trung bình** | SRPF #6 | Elder / Trưởng chi được duyệt `APPROVE` Cửa 1 nhưng bị chặn `START_REVIEW`, `RETURN_FOR_REVISION`, `REJECT` | `mfoPlanProcess.definition.js` |
| **CODE-GAP-16** | 4. BPM / SRPF / History | **Trung bình** | `G-24`, `G-04/05` | `provisional_trees` thiếu trạng thái `NEEDS_REVISION` (chỉ nộp lại từ `DRAFT`/`REJECTED`), song song với mô hình cụm nổi `UNANCHORED_5L` | `provisional-tree.service.js` |
| **CODE-GAP-17** | 6. Ledgers | **Trung bình** | `G-19`, `L-01`, SRPF #1 | `mfoWriteBpl` tái dùng `ticket.correlation_id` thay vì sinh `correlation_id` mới theo từng Action chuẩn SRPF | `mfo.ledger.js`, `nopHandoff.service.js` |
| **CODE-GAP-18** | 5. UI/UX | **Trung bình** | `UX-C01..C13` | 17 vị trí dùng chữ nhỏ `text-[10px]`/`text-[11px]`, nút `px-2 py-0.5` dưới 44px ở modal cụm dự bị, thiếu hỗ trợ giọng nói ở một số màn hình MFO | `ProvisionalTreeEditorModal.jsx`, `MyMfoPlans.jsx`, `MfoReviewForm.jsx`, `AdminMfoPlanPage.jsx` |
| **CODE-GAP-19** | Hygiene | **Thấp** | Repo Hygiene | 414 file `.bak_*` bị commit thẳng vào nhánh `main` của `cmcodes` | Toàn repo `cmcodes` |
| **CODE-GAP-20** | Hygiene / QA | **Thấp** | Test Coverage | Xóa 2 bộ test hồi quy (`amend-mfo-2026-02-nop-handoff-gate.test.js`, `provisional-trees-tenant-context.test.js`) | `Backend/src/tests/` |
| **CODE-GAP-21** | Hygiene | **Thấp** | Production Hygiene | Còn sót `console.info('[GATE2_DEBUG]', ...)` trong luồng ghi sổ Cửa 2 | `Backend/src/modules/mfo/mfo.gate2.js:424` |
| **CODE-GAP-22** | 1. NOP→MFO & ANC | **Thấp** | Data Enum | Lệch fallback `child_type` (`'BIOLOGICAL'` ở BE vs `'CON_DE'` ở FE `UserApprovalForm.jsx`) | `nopHandoff.service.js:389`, `spafMapper.service.js:125,191`, `UserApprovalForm.jsx:1261` |

---

## 3. Phân tích chi tiết từng Gap theo 6 mảng trọng tâm

### Mảng 1 — Luồng NOP → Handoff → MFO (Cửa 1 / Cửa 2) & Ánh xạ ANC-0..4 + ANC-ROOT

#### `CODE-GAP-01` — FE đảo nhãn `ANC-2` / `ANC-3` trái ngược BE & Baseline `G-01` [Cao]
- **Liên kết NOMP:** `G-01` (Đã quyết định — Baseline Bước 2).
- **Hiện trạng trong code:**
  - **Backend (ĐÚNG Baseline):** `Backend/src/modules/mfo/mfo.payload.js:324-334` định nghĩa `SPOUSE_ANCHOR: 'ANC-2'` (`AS_SPOUSE_OF_ANCHOR`) và `PARENT_ANCHOR: 'ANC-3'` (`AS_CHILD_OF_ANCHOR`).
  - **Frontend (SAI Baseline — dùng nhãn đảo `DELTA-06`):**
    - `frontend/src/features/nop-onboarding/components/FtbdAccordionBoard.jsx:389-391`: `if (anchorLvl === 'ANC-3') return 'VO_CHONG';` và `if (anchorLvl === 'ANC-2' && ['CHA', 'ME'].includes(cur)) return cur;` (cũng lặp tại dòng `400, 1460-1462, 1519-1530`).
    - `frontend/src/features/admin/components/UserApprovalForm.jsx:633-634`: gán `'ANC-2': 'Đã biết điểm nối qua Cha / Mẹ trên cây gia phả'`, `'ANC-3': 'Đã biết điểm nối qua Vợ / Chồng trên cây gia phả'` (và dòng `1133, 1187`: `anchorCode === 'ANC-3' ? 'VO_CHONG' : ''`).
- **Chuẩn Baseline NOMP:** `ANC-2 = SPOUSE_ANCHOR`, `ANC-3 = PARENT_ANCHOR`.
- **Tác động:** Sai lệch nghiêm trọng dữ liệu quan hệ phả hệ ngay từ khâu nhập liệu — ứng viên chọn kết nối qua Cha/Mẹ gửi `ANC-2`, nhưng BE ánh xạ sang `SPOUSE_ANCHOR` (`AS_SPOUSE_OF_ANCHOR`).
- **Đề xuất xử lý:** Chuẩn hóa toàn bộ hằng số, nhãn hiển thị và logic `declared_anchor_role` trong `FtbdAccordionBoard.jsx`, `UserApprovalForm.jsx` (và các component liên quan) về đúng Baseline `ANC-2 = Vợ/Chồng (VO_CHONG)`, `ANC-3 = Cha/Mẹ (CHA/ME)`; thêm unit test đối chiếu 1-1 bảng ANC giữa FE và `mfo.payload.js`.

#### `CODE-GAP-02` — Luồng duyệt NOP thực tế không gọi `nopHandoff.service.js`, không lưu `mfo_flow_id` và bỏ qua `DOWNGRADED_TO_ANC0` [Cao]
- **Liên kết NOMP:** `G-02` (Baseline), `G-07`, `G-08`, `G-09`.
- **Hiện trạng trong code:**
  - `Backend/src/modules/onboarding/nopHandoff.service.js` (chứa `resolveMfoFlowFromNop` và lưu `mfo_flow_id` vào `MFO_BOOTSTRAP_SEED`) **không được gọi ở bất kỳ controller/service production nào** (chỉ được import tại `Backend/src/tests/nop-slice2-integration.test.js:30`).
  - Luồng duyệt Admin thực tế từ `UserApprovalForm.jsx:1650-1656` gửi `approvedAnchorMemberId`, `anchorResolutionStatus` (`'CONFIRMED_ANCHOR'` | `'DOWNGRADED_TO_ANC0'`), `grantUnanchored` tới `Backend/src/modules/auth/auth.controller.js:633` → `auth.service.js:3115-3635` (và `membership.service.js:789-1215` cho Multi-Home).
  - Cả `auth.controller.js:633`, `auth.service.js:3115-3126` lẫn `membership.service.js:789` **đều không trích xuất và không xử lý `approvedAnchorMemberId` và `anchorResolutionStatus`**.
  - Khi Admin chọn hạ cấp `DOWNGRADED_TO_ANC0`, không có trường `anchor_level` hay `anchor_type` nào bị ghi đè thành `'ANC-0'`; đồng thời không gọi `resolveMfoFlowFromNop` để ghi bền vững `mfo_flow_id` vào `onboarding_cases.metadata`.
  - Thay vào đó, `auth.service.js:3613-3635` và `membership.service.js:1202-1215` vẫn dùng `caseMeta.rap_seed?.needs_unanchored_grant` và gọi `setUnanchoredGrant`.
- **Chuẩn Baseline NOMP:** Khi Admin duyệt NOP: (1) nếu `DOWNGRADE_TO_ANC0` / `DOWNGRADED_TO_ANC0` phải ghi đè **cả `anchor_level` và `anchor_type` = `'ANC-0'`** (`G-02`), `approvedAnchorMemberId = null`; (2) gọi cửa hứng `resolveMfoFlowFromNop` để lưu bền vững `mfo_flow_id` trong cùng transaction duyệt.
- **Tác động:** Mọi hồ sơ được duyệt qua UI Admin thực tế đều có `mfo_flow_id = null`, khiến toàn bộ logic `readPersistedMfoFlowId` ở `mfo.seed.js`, `mfo.draft.js`, `mfo.service.js`, `mfo.gate2.js` và `AdminMfoPlanPage.jsx` không hoạt động đúng cho người dùng thực.
- **Đề xuất xử lý:** Tích hợp trực tiếp cửa hứng (`resolveMfoFlowFromNop` + xử lý `DOWNGRADE_TO_ANC0` ghi đè cả `anchor_level` lẫn `anchor_type` + lưu bền vững `mfo_flow_id` & `nop_handoff` vào `onboarding_cases.metadata`) vào transaction duyệt của `auth.service.js` và `membership.service.js` (hoặc gọi helper dùng chung với `nopHandoff.service.js`).

#### `CODE-GAP-03` — Hồi quy Cửa 2: `mfoResultProcess.definition.js` chặn `UNANCHORED_5L` khi thiếu `resolvedAnchorMemberId` [Cao]
- **Liên kết NOMP:** `G-03` (Đã quyết định — Baseline Bước 2).
- **Hiện trạng trong code:**
  - `Backend/src/modules/mfo/mfo.service.js:2671-2693`, `Backend/src/modules/mfo/mfo.gate2.js:423-496` và `frontend/src/pages/AdminMfoPlanPage.jsx:349-350,464-482` đều đã có ngoại lệ `isUnanchored5LFlow` cho `UNANCHORED_5L` (`ANC-0`).
  - **Tuy nhiên**, tại `Backend/src/modules/mfo/definitions/mfoResultProcess.definition.js:104-110`, nhánh ngoại lệ `isUnanchored5LFlow` đã bị revert trong chuỗi commit `0c55257..94079c1`, quay về `if (lotMode === 'UNANCHORED')` bắt buộc phải có `resolvedAnchorId`.
- **Chuẩn Baseline NOMP:** Lô `UNANCHORED` có `mfo_flow_id === 'UNANCHORED_5L'` đã lưu **không** bắt buộc `resolvedAnchorMemberId` tại Cửa 2; các lô `UNANCHORED` khác vẫn Fail-Closed.
- **Tác động:** Không thể duyệt ghi sổ Cửa 2 cho bất kỳ cụm nổi `ANC-0 / UNANCHORED_5L` nào (bị SRPF `entryCondition` từ chối ngay trước khi chạy `executeGate2DbMutation`).
- **Đề xuất xử lý:** Khôi phục nhánh kiểm tra `readPersistedMfoFlowId(currentPayload) === 'UNANCHORED_5L'` trong `mfoResultProcess.definition.js:104-110` và bổ sung test hồi quy end-to-end cho cả hai nhánh (`UNANCHORED_5L` được duyệt không cần anchor; `UNANCHORED` không có `mfo_flow_id` bị chặn Fail-Closed).

#### `CODE-GAP-11` — `granted_generation` chưa nối từ NOP Handoff và còn fallback `= 1` ở `mfo.gate2.js` [Trung bình]
- **Liên kết NOMP:** `G-06`.
- **Hiện trạng trong code:** `mfo.service.js:2164-2182` và `mfo.gate2.js:431-438` đã chặn thiếu `granted_generation` cho `UNANCHORED_5L` (`GRANTED_GENERATION_REQUIRED`), nhưng `mfo.gate2.js:540` (`Number(rootPayload.granted_generation || 1)`) và `mfo.gate2.js:775` (`rootPayload.granted_generation ?? reviewBody.granted_generation ?? reviewBody.generation ?? 1`) vẫn còn fallback về đời 1. Ngoài ra `nopHandoff.service.js` chưa truyền sẵn `granted_generation` (nếu Admin đã chốt ở bước NOP).
- **Đề xuất xử lý:** Loại bỏ fallback `|| 1` / `?? 1` tại `mfo.gate2.js:540,775` cho mọi lô không có đời cha hợp lệ (ném `GRANTED_GENERATION_REQUIRED` / `MFO_GENERATION_REQUIRED` theo Fail-Closed); thống nhất trường `granted_generation` xuyên suốt NOP → Cửa 1 → Cửa 2.

#### `CODE-GAP-12` — `CLAN_SETUP` auto-pass Cửa 1 ngay tại `SUBMIT` [Trung bình]
- **Liên kết NOMP:** `G-11`.
- **Hiện trạng trong code:** `Backend/src/modules/mfo/definitions/mfoPlanProcess.definition.js:176` xử lý nhánh `if (isClanSetup)` đặt thẳng `plan_ok = true` để bỏ qua Cửa 1.
- **Đề xuất xử lý:** Kiểm tra và đồng bộ lại quy tắc miễn/không miễn Cửa 1 cho `CLAN_SETUP` (`ANC-ROOT`) kèm log BPL tường minh lý do `AUTO_PASS_GATE1_CLAN_SETUP` và điều kiện guard `CLAN_ADMIN` + `EARLY_CYCLE_CHECK`.

#### `CODE-GAP-22` — Lệch giá trị mặc định `child_type` giữa BE và FE [Thấp]
- **Hiện trạng trong code:** Commit `94079c1` đổi fallback `child_type` sang `'BIOLOGICAL'` tại `nopHandoff.service.js:389` và `spafMapper.service.js:125,191`, nhưng `frontend/src/features/admin/components/UserApprovalForm.jsx:1261` chỉ map `{ CON_DE, CON_NUOI, CON_DAU, CON_RE, KHAC }`.
- **Đề xuất xử lý:** Bổ sung map tương thích (`BIOLOGICAL: 'Con đẻ'`, `ADOPTED: 'Con nuôi'`...) ở FE hoặc chuẩn hóa 1 bộ enum duy nhất giữa SPAF và bảng `members`.

---

### Mảng 2 — Persistence của `mfo_flow_id`, Fail-Closed & Idempotency

#### `CODE-GAP-04` — Mặc định ngầm `anchor_type = 'ANC-0'` phá vỡ Fail-Closed `INVALID_NOP_ANCHOR_LEVEL` [Cao]
- **Liên kết NOMP:** `G-29`, `AMEND-MFO-2026-02` V1.2 Mục 6.5.
- **Hiện trạng trong code:**
  - `Backend/src/modules/onboarding/nopHandoff.service.js:49`: `const anchor = String(spaf?.anchor_type || 'ANC-0').toUpperCase();`
  - `Backend/src/modules/onboarding/nopHandoff.service.js:157`: `anchor_type: spaf.anchor_type || 'ANC-0',`
  - `Backend/src/modules/onboarding/spaf/spafMapper.service.js:235`: `anchor_type: rawInput.anchor_type ?? prev.anchor_type ?? 'ANC-0',`
  - `Backend/src/modules/onboarding/spaf/legacyToSpafAdapter.js:34`: `anchor_type: meta.spaf.anchor_type || 'ANC-0',`
- **Chuẩn Baseline NOMP:** Cửa hứng phải Fail-Closed với `INVALID_NOP_ANCHOR_LEVEL` khi thiếu hoặc sai điểm neo, tuyệt đối không fallback âm thầm sang `ANC-0`.
- **Tác động:** Hồ sơ lỗi/thiếu điểm neo bị âm thầm đẩy vào luồng `UNANCHORED_5L` thay vì bị chặn sớm.
- **Đề xuất xử lý:** Bỏ fallback `|| 'ANC-0'` tại `nopHandoff.service.js:49,157` và `spafMapper.service.js:235` (chỉ giữ `null` nếu chưa khai báo ở bản nháp, và bắt buộc hợp lệ khi `SUBMIT` / `APPROVE` qua `resolveMfoFlowFromNop`).

---

### Mảng 3 — Tenant Context / ALS (S0.1) & Multi-Home

#### `CODE-GAP-05` — Hồi quy S0.1: Mất ALS Tenant Context ở `provisional-trees` & `authority-scope.service.js` [Cao]
- **Liên kết NOMP:** `G-21`, S0.1 Tenant Context Invariant.
- **Hiện trạng trong code:**
  - `Backend/src/modules/mfo/provisional-tree.routes.js` (diff `0c55257..94079c1`): đã bị xóa toàn bộ middleware gán `req.tenantId`, `req.userId` và `runWithTenantContext(...)`.
  - `Backend/src/modules/mfo/provisional-tree.controller.js:19`: đọc `const tenantId = req.tenantId || req.user?.tenantId || req.user?.tenant_id;` — **không đọc `req.user?.activeTenantId`** (sai ngữ cảnh dòng họ khi người dùng Multi-Home chuyển họ).
  - `Backend/src/modules/governance/authority-scope.service.js` (diff `0c55257..94079c1`): bị gỡ `withActiveTenantContext(tenantId, userId, ...)` quanh truy vấn `tx.branches.findMany` và `tx.profile_edit_grants.findMany`.
- **Tác động:** Nguy cơ ném lỗi `TENANT_CONTEXT_MISSING` hoặc đọc sai dòng họ trên các API `/api/provisional-trees/*` khi ALS không được duy trì qua async chain hoặc khi user là Multi-Home.
- **Đề xuất xử lý:** Khôi phục middleware `runWithTenantContext` chuẩn S0.1 (đọc ưu tiên `req.user?.activeTenantId || req.user?.tenantId || req.user?.tenant_id`) trong `provisional-tree.routes.js`, cập nhật `provisional-tree.controller.js` đọc `activeTenantId` đầu tiên, khôi phục bảo vệ ALS trong `authority-scope.service.js` và khôi phục test hồi quy S0.1.

#### `CODE-GAP-06` — `mfo.controller.js` tin `req.query.tenant_id` và nhiều nơi ưu tiên legacy `req.user.tenant_id` trước `activeTenantId` [Cao]
- **Liên kết NOMP:** S0.1 & Multi-Home (`NOMP/04` Mục 3 & 6).
- **Hiện trạng trong code:**
  - `Backend/src/modules/mfo/mfo.controller.js:55-59` (`getSeedContext`): `const tenantId = req.query?.tenant_id || req.query?.tenantId || req.user?.activeTenantId || ...` — cho phép client truyền query `tenant_id` ghi đè JWT `activeTenantId`.
  - `Backend/src/modules/mfo/mfo.controller.js:43` (`buildActorContext`): `tenant_id: req.user?.tenant_id || req.user?.tenantId || null` — bỏ qua `activeTenantId`.
  - `Backend/src/modules/mfo/mfo.ledger.js:18`: `user && (user.tenant_id || user.tenantId || null)` — bỏ qua `activeTenantId`.
  - Các vị trí tương tự: `Backend/src/modules/members/member.controller.js:251` (`req.user?.tenant_id || req.user?.activeTenantId`), `Backend/src/modules/genealogy/entity-resolution.controller.js:184,243`, `Backend/src/modules/tenants/tenant.routes.js:33`.
- **Tác động:** Người dùng Multi-Home khi chuyển sang dòng họ thứ 2 có thể bị đọc seed/ghi BPL nhầm vào dòng họ mặc định cũ; `getSeedContext` có bề mặt rò rỉ dữ liệu cross-tenant nếu không kiểm tra quyền sở hữu `tenant_id`.
- **Đề xuất xử lý:** Loại bỏ đọc `req.query.tenant_id` khỏi `getSeedContext` (lấy duy nhất từ JWT `activeTenantId`, trừ khi có guard `SYSTEM_ADMIN` rõ ràng); chuẩn hóa helper `resolveActiveTenantId(req.user)` ưu tiên `activeTenantId` ở mọi controller/service.

#### `CODE-GAP-07` — Thiếu hoàn toàn Heavy-Write Guard (`X-Active-Tenant-Id`) ở cả BE và FE [Cao]
- **Liên kết NOMP:** Multi-Home (`NOMP/04` Mục 6).
- **Hiện trạng trong code:** Quét toàn bộ `Backend/` và `frontend/` không có bất kỳ tham chiếu nào tới header `X-Active-Tenant-Id` hay middleware `heavyWriteGuard`. *(Ghi nhận tích cực: `auth.service.js:5169` `switchContext` đã kế thừa TTL JWT qua `resolveSwitchExpiresIn`, và `HeaderClanSwitcher.jsx` đã gọi `POST /auth/switch-context`.)*
- **Tác động:** Nếu người dùng mở 2 tab thuộc 2 dòng họ khác nhau rồi đổi họ ở tab A, thao tác duyệt/ghi sổ ở tab B có thể thực thi vào dòng họ A mà không bị chặn.
- **Đề xuất xử lý:** Gắn interceptor gửi `X-Active-Tenant-Id` ở FE `apiClient` cho các request `POST/PUT/PATCH/DELETE`, và thêm middleware BE đối chiếu `X-Active-Tenant-Id === req.user.activeTenantId` (Fail-Closed HTTP 409 `TENANT_CONTEXT_MISMATCH`) cho các nhóm API ghi trọng yếu (NOP approve, MFO Gate 1/2, provisional-trees, member mutations).

---

### Mảng 4 — Máy trạng thái (`G-12`), Tuân thủ SRPF, Vòng lặp Trình ↔ Trả lại ↔ Duyệt & Lịch sử

#### `CODE-GAP-08` — Thiếu Fail-Closed BE & FE cho bút phê và phản hồi theo từng mục ở NOP [Cao]
- **Liên kết NOMP:** `NOMP/07` Mục 2, 3, 4.
- **Hiện trạng trong code:**
  - **Admin trả lại (`auth.controller.js:707`, `auth.service.js:4584`):** `if (Object.keys(cleanSectionNotes).length > 0)` — nếu Admin chỉ điền `adminNote` chung mà không nhập bút phê từng mục, hệ thống vẫn chuyển trạng thái `NEEDS_REVISION` nhưng **bỏ qua toàn bộ khối cập nhật `revision_history` và `revision_deadline_at`**!
  - **EU nộp lại (`auth.service.js:4920-4940`, `FtbdAccordionBoard.jsx:2032`):** Không có kiểm tra Fail-Closed ở cả FE lẫn BE bắt buộc EU phải điền `guest_section_replies[key]` cho từng mục có trong `admin_section_notes` của vòng hiện tại.
- **Tác động:** Phá vỡ tính đầy đủ của chuỗi lịch sử bút phê; EU có thể bấm nộp lại mà không trả lời các mục Admin yêu cầu sửa.
- **Đề xuất xử lý:** Tại BE `returnForRevision`, bắt buộc ít nhất 1 mục trong `sectionNotes` (hoặc luôn ghi nhận vòng vào `revision_history[]`); tại BE `submitRegistrationRevision` và FE `FtbdAccordionBoard.jsx`, đối chiếu mọi key của vòng `admin_section_notes` gần nhất phải có nội dung không rỗng trong `guest_section_replies` trước khi cho phép nộp lại.

#### `CODE-GAP-09` — MFO thiếu phản hồi theo từng mục của EU, thiếu `review_scs` ở Cửa 2 và thiếu Fail-Closed khi trả lại [Cao]
- **Liên kết NOMP:** `NOMP/07` Mục 2, 3, 4.
- **Hiện trạng trong code:**
  - `Backend/src/modules/mfo/mfo.history.js:41-61` (`recordSubmission`): chỉ lưu `snapshot`, `init_scs`, `admin_note`, `review_scs`; **không có trường lưu phản hồi theo từng mục bút phê của người nộp** (`requester_item_replies` / `item_replies`).
  - `frontend/src/pages/AdminMfoPlanPage.jsx:529-534` (`handleReturnResultGate2`): chỉ gửi `{ reason, note: reason }`, không có danh sách bút phê từng mục (`review_scs`) ở Cửa 2.
  - `Backend/src/modules/mfo/definitions/mfoPlanProcess.definition.js:132-155` (`entryCondition`): không có guard Fail-Closed kiểm tra `review_scs` / lý do khi `action === RETURN_FOR_REVISION`.
- **Tác động:** Khi lô MFO lặp qua nhiều vòng sửa ở Cửa 1 hoặc Cửa 2, Admin không thấy giải trình theo từng mục từ EU và Cửa 2 không thể chỉ định lỗi đến từng nút/đời cụ thể.
- **Đề xuất xử lý:** Mở rộng schema `submission_history[]` trong `mfo.history.js` với `requester_item_replies`; bổ sung UI phản hồi từng mục cho EU khi ở `NEEDS_REVISION` (FE + Fail-Closed BE); bổ sung bút phê `review_scs` cho `handleReturnResultGate2` ở Cửa 2.

#### `CODE-GAP-13` — NOP SLA 72h → `SOFT_REJECTED` chưa có cơ chế tự động thực thi [Trung bình]
- **Liên kết NOMP:** `NOMP/07` Mục 1.2 (`NOP-AMEND-003`).
- **Hiện trạng trong code:** `auth.service.js:4598` ghi `revision_deadline_at = now + 72h`, nhưng quét toàn bộ `Backend/src/` không có worker, cron hoặc guard nào xử lý `revision_deadline_at` hay trạng thái `SOFT_REJECTED`.
- **Đề xuất xử lý:** Bổ sung job định kỳ (trong `Backend/src/jobs/`) quét các hồ sơ `NEEDS_REVISION` quá `revision_deadline_at` để chuyển `SOFT_REJECTED`, ghi BPL + gửi thông báo qua Orchestrator.

#### `CODE-GAP-15` — Lệch `contextGuards` cho vai trò Elder / Trưởng chi tại Cửa 1 MFO [Trung bình]
- **Liên kết NOMP:** SRPF Bất biến #6, `NOMP/02` Cửa 1.
- **Hiện trạng trong code:** `Backend/src/modules/mfo/definitions/mfoPlanProcess.definition.js:121-126` cho phép `ELDER`, `BRANCH_HEAD`, `TRUONG_HO`, `TRUONG_TOC`, `TRUONG_NGANH`, `TRUONG_CHI` thực hiện `APPROVE`, nhưng `START_REVIEW`, `RETURN_FOR_REVISION`, `REJECT` chỉ cho `['CLAN_ADMIN', 'SYSTEM_ADMIN']`.
- **Tác động:** Elder / Trưởng chi có quyền duyệt Cửa 1 nhưng không thể bấm tiếp nhận thẩm định hoặc trả về sửa.
- **Đề xuất xử lý:** Đồng bộ danh sách vai trò Cửa 1 giữa `START_REVIEW`, `RETURN_FOR_REVISION`, `APPROVE`, `REJECT` trong `mfoPlanProcess.definition.js` theo đúng RBAC V1.3.

#### `CODE-GAP-16` — `provisional_trees` thiếu trạng thái `NEEDS_REVISION` và chồng lấn mô hình cụm nổi [Trung bình]
- **Liên kết NOMP:** `G-24`, `G-04/G-05`.
- **Hiện trạng trong code:** `Backend/src/modules/mfo/provisional-tree.service.js:345` chỉ cho phép `submitProvisionalTreeGate1` từ `['DRAFT', 'REJECTED']`, không có trạng thái `NEEDS_REVISION` và không dùng SRPF engine.
- **Đề xuất xử lý:** Bổ sung trạng thái `NEEDS_REVISION` (kèm vòng lịch sử bút phê) hoặc quy chuẩn ranh giới rõ giữa Kho Cụm Dự bị (`provisional_trees`) và Cụm nổi `UNANCHORED_5L` sau Cửa 2.

---

### Mảng 5 — UI/UX: Vòng lặp lịch sử, Elder Support & Mobile-First

#### `CODE-GAP-14` — EU NOP không xem được toàn bộ lịch sử bút phê các vòng trước (`revision_history[]`) [Trung bình]
- **Liên kết NOMP:** `NOMP/07` Mục 3.1.
- **Hiện trạng trong code:**
  - Admin (`frontend/src/pages/AdminUserApprovalPage.jsx:725-799`) đã hiển thị đầy đủ `revision_history[]` theo từng vòng.
  - EU (`frontend/src/features/nop-onboarding/pages/NopOnboardingPage.jsx:367-369`) chỉ trích xuất `meta.revision_section_notes` (vòng mới nhất), không nạp và không hiển thị `meta.revision_history[]`.
- **Đề xuất xử lý:** Truyền đầy đủ `revision_history[]` vào state của `NopOnboardingPage.jsx` và hiển thị khối "Lịch sử các vòng trao đổi trước" (thu gọn/mở rộng) ngay trên màn hình sửa hồ sơ của EU; bổ sung trạng thái Fail-Closed khóa nút nộp khi tải dữ liệu lịch sử lỗi.

#### `CODE-GAP-18` — Chưa đạt đầy đủ chuẩn Elder Support & Mobile-First trên một số màn hình MFO [Trung bình]
- **Liên kết NOMP:** `NOMP/07` Mục 3.4 (`UX-C01..UX-C13`).
- **Hiện trạng trong code:**
  - *Điểm đạt:* `NopOnboardingPage`, `UserApprovalForm`, `MfoHistoryChain` đã tích hợp đọc giọng nói (`ZoneVoiceButton` / `AudioHelpButton`), nhiều nút MFO đã dùng `min-h-[44px]` / `min-h-[48px]` / `min-h-[52px]`.
  - *Điểm chưa đạt:* 17 vị trí dùng cỡ chữ nhỏ `text-[10px]` / `text-[11px]` tại `ProvisionalTreeEditorModal.jsx:224-339`, `MyMfoPlans.jsx:314,320,395`, `MfoReviewForm.jsx:257`, `MfoHistoryChain.jsx:299`, `MfoSeedModeBanner.jsx:65`; nút thao tác nhỏ `px-2 py-0.5 text-[11px]` (dưới ngưỡng chạm 44px) tại `ProvisionalTreeEditorModal.jsx:314,326`; thiếu nút đọc giọng nói hỗ trợ người cao tuổi tại `AdminMfoPlanPage.jsx` và `ProvisionalTreeEditorModal.jsx`.
- **Đề xuất xử lý:** Nâng toàn bộ nhãn/nút nhỏ lên tối thiểu `text-sm` (14px) / `text-base` (16px) cho nội dung chính và vùng chạm tối thiểu `min-h-[44px]` (hoặc `52px` cho nút chính theo `NOP-UXD-001`); bổ sung `AudioHelpButton` ở các màn hình hướng dẫn/thẩm định.

---

### Mảng 6 — Business Ledger, Communication Ledger & Repo Hygiene

#### `CODE-GAP-10` — Communication Ledger đứt gãy ở cả MFO và NOP [Cao]
- **Liên kết NOMP:** `NOMP/04` Mục 7.2 (`LC-04..LC-09`), SRPF Bất biến #3 & Mục 9.3.
- **Hiện trạng trong code:**
  - `Backend/src/shared/frameworks/srpf/communication/CommunicationHook.js:34-41`:
    - **Thiếu hoàn toàn `MFO_RESULT_RETURN_FOR_REVISION`** → khi Admin trả tờ khai Cửa 2 về sửa, `CommunicationHook.js:154` bỏ qua gửi thông báo (`skip emit — unmapped event_type`).
    - Map `MFO_PLAN_RETURN_FOR_REVISION` thành `'MFO_PLAN_REJECTED'` thay vì sự kiện yêu cầu chỉnh sửa riêng.
    - Chưa ghi snapshot bất biến `target_name` theo SRPF Mục 9.3.
  - Luồng NOP và Membership (`auth.service.js:3939`, `membership.service.js:1441`, `onboardingApprovalGuard.service.js:102`, `onboardingExpire.worker.js:168`) gọi thẳng `basePrisma.notifications.create` / `tx.notifications.create` thay vì đi qua Unified Communication Orchestrator (`silentEmit`) sau commit.
- **Tác động:** EU không nhận được thông báo khi tờ khai Cửa 2 bị trả về sửa; thông báo NOP không đồng bộ đa kênh (`IN_APP`, `WEB_PUSH`, `EMAIL`) và không chuẩn hóa truy vết `correlation_id`.
- **Đề xuất xử lý:** Bổ sung mapping `MFO_RESULT_RETURN_FOR_REVISION` (và tách sự kiện `MFO_PLAN_REVISION_REQUESTED` / `MFO_RESULT_REVISION_REQUESTED` trong enum Prisma nếu cần), gắn `target_name` snapshot bất biến, và chuyển các điểm gọi `notifications.create` trực tiếp trong NOP/Membership sang Communication Orchestrator chạy post-commit.

#### `CODE-GAP-17` — Tái sử dụng `ticket.correlation_id` trên `mfoWriteBpl` thay vì 1 `correlation_id` mới cho mỗi Action [Trung bình]
- **Liên kết NOMP:** `G-19`, `L-01`, SRPF Bất biến #1 & #2.
- **Hiện trạng trong code:** `Backend/src/modules/mfo/mfo.ledger.js:44-47` ưu tiên `ticket.correlation_id` cố định của phiếu thay vì `correlation_id` sinh mới cho từng hành động.
- **Đề xuất xử lý:** Tách rõ `case_correlation_id` (cấp hồ sơ/phiếu) và `action_correlation_id` (sinh mới cho mỗi Action quan trọng qua `CorrelationFactory`), ghi đồng bộ vào cả Business Ledger và Communication Ledger.

#### `CODE-GAP-19`, `CODE-GAP-20`, `CODE-GAP-21` — Vệ sinh mã nguồn & Hồi quy kiểm thử [Thấp]
- **`CODE-GAP-19`:** Có **414 file `.bak_*`** nằm trong git tree của `cmcodes` (`main`), gây nhiễu công cụ tìm kiếm/review và phình kích thước repo. Cần xóa toàn bộ `*.bak*` khỏi git và thêm `*.bak*` vào `.gitignore`.
- **`CODE-GAP-20`:** Hai bộ test `Backend/src/tests/amend-mfo-2026-02-nop-handoff-gate.test.js` (490 dòng) và `Backend/src/tests/provisional-trees-tenant-context.test.js` (202 dòng) đã bị xóa trong `0c55257..94079c1`. Cần khôi phục và gắn vào pipeline CI.
- **`CODE-GAP-21`:** `Backend/src/modules/mfo/mfo.gate2.js:424` còn dòng `console.info('[GATE2_DEBUG]', ...)` — cần gỡ hoặc chuyển sang structured logger mức `debug`.

---

## 4. Ma trận xác minh nhanh theo danh mục kiểm tra NOMP

| Hạng mục kiểm tra | Trạng thái tại `94079c1` | Ghi chú bằng chứng |
| :--- | :---: | :--- |
| Baseline **G-01** (`ANC-2=SPOUSE`, `ANC-3=PARENT`) | ❌ Lệch ở FE | BE đúng (`mfo.payload.js:324-334`); FE đảo (`FtbdAccordionBoard.jsx:389`, `UserApprovalForm.jsx:633`) |
| Baseline **G-02** (`DOWNGRADE_TO_ANC0` ghi đè cả 2 trường) | ❌ Chưa làm ở BE | `auth.controller.js:633` & `auth.service.js:3115` bỏ qua `anchorResolutionStatus` |
| Baseline **G-03** (`UNANCHORED_5L` không cần anchor ở Cửa 2) | ❌ Hồi quy ở BE | `mfoResultProcess.definition.js:104-110` bị revert; cộng thêm `mfo_flow_id` chưa được lưu ở luồng duyệt thật |
| Baseline **G-12** (6 trạng thái + 3 cờ MFO) | ✅ Đạt ở MFO | `mfo.service.js:1118-1120,1512-1514` khớp; chỉ còn `provisional_trees` thiếu `NEEDS_REVISION` |
| Tenant Context / ALS (S0.1) | ❌ Hồi quy | `provisional-tree.routes.js` mất middleware; `mfo.controller.js:55` đọc `req.query.tenant_id` |
| Multi-Home (`switch-context`, TTL, Heavy-Write Guard) | ⚠️ Một phần | `switchContext` + kế thừa TTL đã có (`auth.service.js:5169`); thiếu Heavy-Write Guard `X-Active-Tenant-Id` |
| NOP Revision Loop & Per-Item Replies | ⚠️ Một phần | Có `revision_history[]` ở Admin; thiếu Fail-Closed BE/FE & EU chưa xem được các vòng trước |
| MFO Revision Loop & Per-Item Replies | ❌ Thiếu | Không có `requester_item_replies` ở `mfo.history.js`; Cửa 2 trả lại thiếu `review_scs` |
| Business Ledger (`writeBpl` trong TX) | ⚠️ Một phần | `mfoWriteBpl` bắt buộc `txClient`, nhưng dùng `user.tenant_id` cũ & tái dùng `ticket.correlation_id` |
| Communication Ledger (Orchestrator post-commit) | ❌ Đứt gãy | Thiếu `MFO_RESULT_RETURN_FOR_REVISION`; NOP gọi thẳng `notifications.create` |
| Elder Support & Mobile-First | ⚠️ Một phần | Có Voice ở NOP & `MfoHistoryChain`; còn 17 chỗ `text-[10px/11px]` & nút nhỏ dưới 44px ở MFO |

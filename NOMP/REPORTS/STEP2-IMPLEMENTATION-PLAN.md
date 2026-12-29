# STEP 2 — IMPLEMENTATION PLAN (KẾ HOẠCH TRIỂN KHAI KHẮC PHỤC GAP)

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Cơ sở lập kế hoạch** | [`STEP2-GAPS-ANALYSIS-REPORT.md`](./STEP2-GAPS-ANALYSIS-REPORT.md) (22 Gaps: 10 Cao, 8 Trung bình, 4 Thấp) |
| **Repo mục tiêu** | `https://github.com/QuangAGS/cmcodes` (từ nền `main` @ `94079c1`) |
| **Baseline NOMP** | `CM-Docs/NOMP/` @ `6345d57` (Hybrid Baseline: `G-01`, `G-02`, `G-03`, `G-12`) |
| **Nguyên tắc thực thi** | Tuân thủ QX Q1–Q4 (bảo tồn chức năng không liên quan, không phá vỡ dữ liệu hiện hữu, mỗi pha có bộ test hồi quy xanh trước khi sang pha kế tiếp) |

---

## Tổng quan lộ trình 4 Pha

| Pha | Mức ưu tiên | Mục tiêu chính | Các Gap xử lý | Điều kiện ra cổng (Exit Gate) |
| :---: | :---: | :--- | :--- | :--- |
| **Phase 0** | **P0 — Hotfix / Blocker** | Vá ngay các lỗi hồi quy & sai lệch nghiêm trọng nhất trên 4 quyết định Baseline và S0.1 Tenant Isolation | `CODE-GAP-01`, `02`, `03`, `04`, `05`, `06` | 100% test ANC-0..4 + `DOWNGRADE_TO_ANC0` + Gate 2 `UNANCHORED_5L` + S0.1 `provisional-trees` xanh |
| **Phase 1** | **P1 — Multi-Home, Continuity & Ledgers** | Khép kín an toàn Multi-Home (Heavy-Write Guard), đồng bộ `granted_generation`, Business Ledger & Communication Ledger chuẩn SRPF | `CODE-GAP-07`, `10`, `11`, `12`, `15`, `17` | Mọi Action NOP/MFO sinh đúng Correlation, ghi BPL trong TX, gửi thông báo post-commit đủ sự kiện |
| **Phase 2** | **P2 — BPM Revision Loop & History UI** | Hoàn thiện vòng lặp trình ↔ trả lại ↔ duyệt lại Fail-Closed, phản hồi theo từng mục và lịch sử đầy đủ cho cả EU và Admin | `CODE-GAP-08`, `09`, `13`, `14`, `16` | Không thể trả lại thiếu bút phê, không thể nộp lại thiếu giải trình từng mục; EU & Admin xem đủ mọi vòng |
| **Phase 3** | **P3 — Elder Support, Mobile-First & Hygiene** | Đạt chuẩn UX người cao tuổi/di động, dọn 414 file `.bak_*`, khôi phục & mở rộng bộ test hồi quy CI | `CODE-GAP-18`, `19`, `20`, `21`, `22` | Không còn chữ `<14px` hay nút `<44px` ở luồng chính, sạch `.bak_*`, CI test suite chạy tự động |

---

## Phase 0 (P0 — Hotfix & Baseline Alignment — Ưu tiên Cao nhất)

> **Mục tiêu:** Chặn ngay sai lệch dữ liệu quan hệ phả hệ (`G-01`), nối thông mạch NOP Approve → Handoff → MFO (`G-02`, `mfo_flow_id`), khôi phục Cửa 2 cho `UNANCHORED_5L` (`G-03`) và vá hồi quy cô lập tenant S0.1.

### W0.1 — Khôi phục ánh xạ chuẩn `G-01` trên Frontend (`CODE-GAP-01`)
- **File mục tiêu (FE):**
  - `frontend/src/features/nop-onboarding/components/FtbdAccordionBoard.jsx` (`:385-405, 1460-1535`)
  - `frontend/src/features/admin/components/UserApprovalForm.jsx` (`:630-640, 1130-1190`)
- **Công việc:** Đổi lại đúng chuẩn Baseline: `ANC-2` = Vợ/Chồng (`VO_CHONG`, `SPOUSE_ANCHOR`), `ANC-3` = Cha/Mẹ (`CHA`/`ME`, `PARENT_ANCHOR`). Rà thêm các component triage/review khác để bảo đảm không còn chuỗi `DELTA-06` đảo nhãn.
- **Tiêu chí nghiệm thu (AC):** Chọn "Qua Vợ/Chồng" trên FE gửi `ANC-2` và BE `resolveMfoFlowFromNop` trả `SPOUSE_ANCHOR` / `AS_SPOUSE_OF_ANCHOR`; chọn "Qua Cha/Mẹ" gửi `ANC-3` và BE trả `PARENT_ANCHOR` / `AS_CHILD_OF_ANCHOR`.
- **An toàn dữ liệu (QX):** Kiểm tra DB xem đã có hồ sơ cũ lưu nhầm `ANC-2`/`ANC-3` hay chưa trước khi deploy; nếu có, lập script rà soát đối chiếu `declared_anchor_role` với `anchor_type`.

### W0.2 — Nối luồng duyệt NOP thực tế qua Cửa hứng & hỗ trợ `G-02` (`CODE-GAP-02`, `CODE-GAP-04`)
- **File mục tiêu (BE):**
  - `Backend/src/modules/auth/auth.controller.js` (`:633`)
  - `Backend/src/modules/auth/auth.service.js` (`:3115-3645`)
  - `Backend/src/modules/membership/membership.controller.js`, `membership.service.js` (`:789-1220`)
  - `Backend/src/modules/onboarding/nopHandoff.service.js` (`:49, 157`)
  - `Backend/src/modules/onboarding/spaf/spafMapper.service.js` (`:235`)
- **Công việc:**
  1. Trích xuất `approvedAnchorMemberId` và `anchorResolutionStatus` trong `auth.controller.js` & `membership.controller.js`.
  2. Trong cùng transaction duyệt (`DA_DUYET`): nếu `anchorResolutionStatus` là `DOWNGRADE_TO_ANC0` / `DOWNGRADED_TO_ANC0`, ghi đè **cả `anchor_level = 'ANC-0'` và `anchor_type = 'ANC-0'`**, đặt `approvedAnchorMemberId = null`, `anchor_resolution_status = 'DOWNGRADED_TO_ANC0'`.
  3. Gọi `resolveMfoFlowFromNop(seed, spaf)` (Fail-Closed `INVALID_NOP_ANCHOR_LEVEL`, bỏ fallback `|| 'ANC-0'` ở `nopHandoff.service.js` & `spafMapper.service.js`) và lưu bền vững `mfo_flow_id`, `anchor_level`, `nop_handoff` vào `onboarding_cases.metadata` (cả khi đi qua `auth.service.js` lẫn `membership.service.js`).
- **Tiêu chí nghiệm thu (AC):** Mọi hồ sơ được duyệt qua UI Admin đều có `metadata.nop_handoff.mfo_flow_id` hợp lệ; hồ sơ hạ cấp về `ANC-0` có cả `anchor_level === 'ANC-0'`, `anchor_type === 'ANC-0'`, `mfo_flow_id === 'UNANCHORED_5L'`; hồ sơ thiếu điểm neo trả HTTP 400 `INVALID_NOP_ANCHOR_LEVEL`.

### W0.3 — Khôi phục ngoại lệ Cửa 2 cho `UNANCHORED_5L` theo `G-03` (`CODE-GAP-03`)
- **File mục tiêu (BE):**
  - `Backend/src/modules/mfo/definitions/mfoResultProcess.definition.js` (`:25, 102-115`)
- **Công việc:** Import `readPersistedMfoFlowId` từ `../mfo.payload.js` và khôi phục nhánh `const isUnanchored5LFlow = lotMode === 'UNANCHORED' && readPersistedMfoFlowId(currentPayload) === 'UNANCHORED_5L';` để chỉ bắt buộc `resolvedAnchorId` khi `lotMode === 'UNANCHORED' && !isUnanchored5LFlow`.
- **Tiêu chí nghiệm thu (AC):** Lô `UNANCHORED_5L` có `granted_generation >= 1` duyệt Cửa 2 thành công không cần `resolvedAnchorMemberId` và ghi sổ nút gốc Line 0 độc lập (`father_id = null`, `mother_id = null`, `status = 'CHINH_THUC'`); lô `UNANCHORED` không có `mfo_flow_id` vẫn bị chặn với `ANCHOR_MEMBER_REQUIRED`.

### W0.4 — Vá hồi quy Tenant Context / ALS (S0.1) & ưu tiên `activeTenantId` (`CODE-GAP-05`, `CODE-GAP-06`)
- **File mục tiêu (BE):**
  - `Backend/src/modules/mfo/provisional-tree.routes.js`
  - `Backend/src/modules/mfo/provisional-tree.controller.js` (`:19`)
  - `Backend/src/modules/governance/authority-scope.service.js`
  - `Backend/src/modules/mfo/mfo.controller.js` (`:43, 55-59, 598, 627`)
  - `Backend/src/modules/mfo/mfo.ledger.js` (`:18`)
  - `Backend/src/modules/members/member.controller.js` (`:251`), `Backend/src/modules/genealogy/entity-resolution.controller.js` (`:184, 243`), `Backend/src/modules/tenants/tenant.routes.js` (`:33`)
- **Công việc:**
  1. Khôi phục middleware gắn `req.tenantId` (ưu tiên `req.user?.activeTenantId`) + `runWithTenantContext` trong `provisional-tree.routes.js` và bảo vệ ALS trong `authority-scope.service.js`.
  2. Gỡ bỏ việc lấy `req.query.tenant_id` trước JWT trong `mfo.controller.js:getSeedContext` (chỉ dùng `activeTenantId` từ JWT đã xác thực).
  3. Tạo và dùng thống nhất helper `resolveActiveTenantId(req.user)` (ưu tiên `activeTenantId || tenantId || tenant_id`) trên toàn bộ controller/service nêu trên.
- **Tiêu chí nghiệm thu (AC):** User Multi-Home chuyển sang họ B gọi `/api/provisional-trees/*` và `/api/mfo/plans/seed-context` luôn nhận đúng dữ liệu họ B; truyền `?tenant_id=<họ khác>` không thể đọc dữ liệu họ khác.

---

## Phase 1 (P1 — Multi-Home Guard, Continuity & Ledgers)

### W1.1 — Triển khai Heavy-Write Guard `X-Active-Tenant-Id` (`CODE-GAP-07`)
- **File mục tiêu:** FE `frontend/src/lib/apiClient.js` (hoặc interceptor axios chung); BE middleware mới `Backend/src/middlewares/heavyWriteTenantGuard.middleware.js` gắn vào routes NOP approve, MFO Gate 1/2, provisional-trees, member mutations.
- **AC:** Mọi request ghi trọng yếu gửi kèm header `X-Active-Tenant-Id`; nếu khác `req.user.activeTenantId` trên JWT → BE trả HTTP 409 `TENANT_CONTEXT_MISMATCH` và không thực thi mutation.

### W1.2 — Khép kín Communication Ledger & Business Ledger chuẩn SRPF (`CODE-GAP-10`, `CODE-GAP-17`)
- **File mục tiêu (BE):**
  - `Backend/src/shared/frameworks/srpf/communication/CommunicationHook.js`
  - `Backend/src/modules/mfo/mfo.ledger.js`
  - `Backend/src/modules/auth/auth.service.js` (`:3939`), `membership.service.js` (`:1441`), `onboardingApprovalGuard.service.js` (`:102`), `onboardingExpire.worker.js` (`:168`)
- **Công việc:**
  1. Bổ sung mapping `MFO_RESULT_RETURN_FOR_REVISION` và tách rõ thông báo trả sửa khỏi từ chối trong `CommunicationHook.js`; lưu snapshot bất biến `target_name`.
  2. Chuyển các lệnh ghi `notifications.create` trực tiếp ở NOP/Membership sang Communication Orchestrator (`silentEmit`) chạy post-commit mang cùng `correlation_id`.
  3. Tách `case_correlation_id` và `action_correlation_id` trong `mfo.ledger.js` để mỗi Action quan trọng có 1 `correlation_id` riêng (khớp SRPF Bất biến #1 & #2).

### W1.3 — Chuẩn hóa `granted_generation`, `CLAN_SETUP` và quyền Elder Cửa 1 (`CODE-GAP-11`, `CODE-GAP-12`, `CODE-GAP-15`)
- **File mục tiêu (BE):** `mfo.gate2.js` (`:540, 775`), `mfoPlanProcess.definition.js` (`:121-126, 176`).
- **Công việc:** Bỏ fallback `|| 1` / `?? 1` khi thiếu đời ở `mfo.gate2.js`; mở quyền `START_REVIEW`, `RETURN_FOR_REVISION`, `REJECT` tại Cửa 1 cho nhóm vai trò Elder / Trưởng chi ngang hàng `APPROVE`; ghi log BPL tường minh cho nhánh `CLAN_SETUP` auto-pass Cửa 1.

---

## Phase 2 (P2 — BPM Revision Loop, Per-Item History & Admin/EU UI)

### W2.1 — Fail-Closed vòng Trả lại ↔ Nộp lại NOP & Lịch sử đầy đủ cho EU (`CODE-GAP-08`, `CODE-GAP-13`, `CODE-GAP-14`)
- **File mục tiêu:**
  - BE: `auth.controller.js`, `auth.service.js` (`:4580-4640, 4905-4970`), job mới `Backend/src/jobs/nopRevisionExpire.worker.js`
  - FE: `NopOnboardingPage.jsx` (`:367`), `FtbdAccordionBoard.jsx` (`:2032`)
- **Công việc:**
  1. BE `returnForRevision`: bắt buộc có bút phê theo mục (Fail-Closed HTTP 400 nếu thiếu) và luôn ghi vòng mới vào `revision_history[]`.
  2. BE `submitRegistrationRevision` & FE `FtbdAccordionBoard.jsx`: Fail-Closed bắt buộc EU điền đủ `guest_section_replies[k]` cho mọi mục có trong `admin_section_notes` của vòng hiện tại.
  3. FE `NopOnboardingPage.jsx`: nạp và hiển thị đầy đủ `revision_history[]` của các vòng trước cho EU; khóa nút nộp nếu tải lịch sử thất bại.
  4. Tạo worker định kỳ quét `revision_deadline_at < now` (quá 72h) chuyển `NEEDS_REVISION` → `SOFT_REJECTED` kèm BPL + thông báo Orchestrator.

### W2.2 — Phản hồi theo từng mục ở MFO, Bút phê Cửa 2 & Vòng sửa `provisional_trees` (`CODE-GAP-09`, `CODE-GAP-16`)
- **File mục tiêu:**
  - BE: `mfo.history.js`, `mfoPlanProcess.definition.js`, `mfoResultProcess.definition.js`, `provisional-tree.service.js`
  - FE: `AdminMfoPlanPage.jsx` (`:529-534`), `MfoReviewForm.jsx`, `MfoHistoryChain.jsx`, `OpMfoWorkbenchPage.jsx`
- **Công việc:**
  1. Bổ sung `requester_item_replies` vào `submission_history[]` trong `mfo.history.js`, thêm UI phản hồi theo từng mục cho EU và guard Fail-Closed ở BE.
  2. Bổ sung bút phê từng mục `review_scs` cho thao tác trả lại Cửa 2 (`handleReturnResultGate2`) và guard Fail-Closed ở `entryCondition` cho `RETURN_FOR_REVISION`.
  3. Thêm trạng thái `NEEDS_REVISION` (hoặc quy chuẩn vòng sửa) cho `provisional_trees`.

---

## Phase 3 (P3 — Elder Support, Mobile-First, Test & Repo Hygiene)

### W3.1 — Nâng chuẩn Elder Support & Mobile-First cho MFO (`CODE-GAP-18`, `CODE-GAP-22`)
- **File mục tiêu (FE):** `ProvisionalTreeEditorModal.jsx`, `MyMfoPlans.jsx`, `MfoReviewForm.jsx`, `MfoHistoryChain.jsx`, `MfoSeedModeBanner.jsx`, `AdminMfoPlanPage.jsx`, `UserApprovalForm.jsx`.
- **Công việc:** Thay toàn bộ `text-[10px]` / `text-[11px]` bằng tối thiểu `text-sm` (14px) / `text-base` (16px); nâng nút nhỏ `px-2 py-0.5` lên `min-h-[44px]`; bổ sung `AudioHelpButton` trên `AdminMfoPlanPage.jsx` và `ProvisionalTreeEditorModal.jsx`; đồng bộ nhãn `child_type` (`BIOLOGICAL` / `CON_DE`).

### W3.2 — Dọn vệ sinh repo & Khôi phục bộ test hồi quy CI (`CODE-GAP-19`, `CODE-GAP-20`, `CODE-GAP-21`)
- **Công việc:**
  1. Xóa toàn bộ **414 file `.bak_*`** khỏi git tracking và bổ sung `*.bak*` vào `.gitignore`.
  2. Gỡ `console.info('[GATE2_DEBUG]', ...)` tại `Backend/src/modules/mfo/mfo.gate2.js:424`.
  3. Khôi phục và cập nhật 2 bộ test hồi quy (`amend-mfo-2026-02-nop-handoff-gate.test.js`, `provisional-trees-tenant-context.test.js`), bổ sung test cho `G-01`, `G-02`, `G-03`, Heavy-Write Guard và vòng lặp `revision_history` Fail-Closed.

---

## Thứ tự thực thi & Quản trị rủi ro

1. **Thực thi tuần tự theo Pha (Phase 0 → Phase 1 → Phase 2 → Phase 3);** không gộp Phase 0 với refactor diện rộng để dễ rollback từng PR độc lập.
2. **Mỗi PR của Phase 0** phải kèm tối thiểu 1 test tự động tái hiện đúng lỗi trước khi sửa và chứng minh xanh sau khi sửa.
3. **Bảo toàn dữ liệu đang vận hành (QX Q1):** Với `CODE-GAP-01` (đảo nhãn ANC-2/3 ở FE) và `CODE-GAP-02` (thiếu `mfo_flow_id` ở hồ sơ cũ đã duyệt), cần chạy kiểm tra read-only trên dữ liệu hiện có trước khi quyết định có cần migration script bổ sung hay không.

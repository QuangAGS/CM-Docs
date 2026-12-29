# STEP 2 — IMPLEMENTATION REVIEW REPORT (BÁO CÁO RÀ SOÁT TRIỂN KHAI)

| Thuộc tính | Nội dung |
| :--- | :--- |
| **Ngày rà soát** | 2026-12-29 |
| **Repo mã nguồn đã kiểm toán** | [QuangAGS/cmcodes](https://github.com/QuangAGS/cmcodes), nhánh `main` @ `c0aa98b` (`c0aa98bf796e0428e23aee9095b87c98d479ce0a`) |
| **Mốc so sánh** | `94079c1` (`94079c1907e80dfa6585f741fbc945ce6882f7e2`, `WHOLE REVIEW`) — commit được dùng trong lần kiểm toán Bước 2 trước |
| **Repo tài liệu đối chiếu** | [QuangAGS/CM-Docs](https://github.com/QuangAGS/CM-Docs), nhánh `main` @ `6e0b647` (`6e0b6477c9a1d4117d2b7bda2b63a3f9028e3181`) |
| **Tài liệu đối chiếu** | [STEP2-GAPS-ANALYSIS-REPORT.md](./STEP2-GAPS-ANALYSIS-REPORT.md), [STEP2-IMPLEMENTATION-PLAN.md](./STEP2-IMPLEMENTATION-PLAN.md) và bộ Baseline NOMP |
| **Phạm vi thay đổi** | 1 commit `c0aa98b` (`feat(nomp): complete Phase 0-3 alignment ...`), thay đổi 20 file mã nguồn (13 file BE sửa, 2 file BE mới, 5 file FE sửa) và xóa 414 file `.bak_*` |
| **Phương pháp** | Rà soát chỉ đọc mã nguồn BE & FE, đối chiếu từng `CODE-GAP-01` → `CODE-GAP-22`, kiểm tra cú pháp và chạy test hiện có |

## 1. Tổng hợp

### 1.1. Tóm tắt mức độ hoàn thành tổng thể

Commit `c0aa98b` **chưa hoàn tất** `STEP2-IMPLEMENTATION-PLAN.md`. Mức độ hoàn thành thực chất ước tính **~35%** (ước lượng định tính từ việc đọc mã và chạy test, không phải tỷ lệ đo tự động).

| Trạng thái | Số lượng | Tỷ lệ | Danh sách `CODE-GAP` |
| :--- | :---: | :---: | :--- |
| **PASS** | 3/22 | 13.6% | 03, 11, 17 |
| **PARTIAL** | 9/22 | 40.9% | 04, 05, 06, 08, 10, 14, 15, 19, 20 |
| **BUG/PARTIAL** | 4/22 | 18.2% | 01, 02, 07, 09 |
| **MISSING** | 6/22 | 27.3% | 12, 13, 16, 18, 21, 22 |
| **Tổng cộng** | **22/22** | **100%** | 01 → 22 |

- Baseline **G-12** (6 trạng thái MFO + 3 cờ `plan_ok`, `result_submitted`, `result_ok`) đã đạt phần cốt lõi từ `94079c1` và **vẫn PASS**.
- **Sẵn sàng deploy: Chưa sẵn sàng deploy (Not Ready).** Còn 4 lỗi logic/runtime nghiêm trọng (`CODE-GAP-01`, `02`, `07`, `09`) và các blocker Phase 0, đặc biệt là cô lập tenant S0.1 (`CODE-GAP-05`, `06`).
- Trong 10 Gap mức **Cao** (`CODE-GAP-01` → `10`), chỉ `CODE-GAP-03` đạt **PASS**; 9 Gap mức Cao còn lại chưa đóng.

### 1.2. Bảng điểm theo Pha (Phase 0–3)

| Pha | Gap phụ trách | PASS | PARTIAL | BUG/PARTIAL | MISSING | Hoàn thành ước tính |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **Phase 0** (P0 — Hotfix, Baseline, Tenant) | 01, 02, 03, 04, 05, 06 | 1 (03) | 3 (04, 05, 06) | 2 (01, 02) | 0 | **~40%** |
| **Phase 1** (P1 — Multi-Home & Ledgers) | 07, 10, 11, 12, 15, 17 | 2 (11, 17) | 2 (10, 15) | 1 (07) | 1 (12) | **~45%** |
| **Phase 2** (P2 — BPM Revision & UI) | 08, 09, 13, 14, 16 | 0 | 2 (08, 14) | 1 (09) | 2 (13, 16) | **~20%** |
| **Phase 3** (P3 — UX, Test & Hygiene) | 18, 19, 20, 21, 22 | 0 | 2 (19, 20) | 0 | 3 (18, 21, 22) | **~25%** |
| **Tổng cộng** | **22 Gap** | **3** | **9** | **4** | **6** | **~35%** |

### 1.3. Đối chiếu 4 quyết định Baseline đã khóa

| Baseline | Quyết định đã khóa | Trạng thái | Bằng chứng tại `c0aa98b` |
| :--- | :--- | :---: | :--- |
| **G-01** | `ANC-2 = SPOUSE_ANCHOR`, `ANC-3 = PARENT_ANCHOR` | **BUG/PARTIAL** | BE đúng tại `Backend/src/modules/mfo/mfo.payload.js:324-325,333-334`. `FtbdAccordionBoard.jsx:389-400,1460-1530` và `UserApprovalForm.jsx:633-634,1133,1187` đã sửa. Vẫn đảo nhãn tại `nopTerminology.js:119-128`, `useNopDraft.js:104` và `NopAnchorMemberPicker.jsx:47-59`. |
| **G-02** | `DOWNGRADE_TO_ANC0` bắt buộc ghi đè cả `anchor_level` và `anchor_type` | **BUG/PARTIAL** | Nhánh hạ cấp ghi cả hai trường vào `spaf` và `anchor_spec` (`auth.service.js:3641-3656`), nhưng `auth.controller.js:625-669` và `membership.controller.js:164-194` không truyền tham số quyết định từ request. `membership.service.js:1228` gây `ReferenceError` và bị nuốt lỗi tại `:1270-1274`. |
| **G-03** | `UNANCHORED_5L` (`ANC-0`) không bắt buộc `resolvedAnchorMemberId` tại Cửa 2 | **PASS** | `Backend/src/modules/mfo/definitions/mfoResultProcess.definition.js:1,105-118` khôi phục ngoại lệ. Lô `UNANCHORED` không thuộc `UNANCHORED_5L` vẫn phải có điểm neo. Điều kiện tiền đề: ticket phải có `mfo_flow_id` đã lưu, phụ thuộc vào việc sửa `CODE-GAP-02`. |
| **G-12** | 6 trạng thái + 3 cờ `plan_ok`, `result_submitted`, `result_ok` | **PASS** | `Backend/src/modules/mfo/mfo.service.js:1118-1120,1512-1514` giữ nguyên 3 cờ; 6 trạng thái `DRAFT`, `PENDING`, `UNDER_REVIEW`, `NEEDS_REVISION`, `APPROVED`, `REJECTED` có trong `Backend/prisma/schema.prisma:2390-2396`. Không có thay đổi làm hồi quy mô hình này. Còn tồn phụ: `provisional_trees` (`CODE-GAP-16`) và quyền Elder (`CODE-GAP-15`). |

---

## 2. Bảng chi tiết từng hạng mục CODE-GAP-01 → CODE-GAP-22

Quy ước đường dẫn viết tắt:

| Nhóm | Thư mục |
| :--- | :--- |
| `auth.*`, `membership.*` | `Backend/src/modules/auth/`, `Backend/src/modules/membership/` |
| `mfo.*`, `provisional-tree.*`, các file `*.definition.js` | `Backend/src/modules/mfo/` (definition nằm trong `mfo/definitions/`) |
| `nopHandoff.service.js`, `spafMapper.service.js`, `legacyToSpafAdapter.js` | `Backend/src/modules/onboarding/` (hai file SPAF nằm trong `onboarding/spaf/`) |
| `CommunicationHook.js` | `Backend/src/shared/frameworks/srpf/communication/` |
| `FtbdAccordionBoard.jsx`, `NopAnchorMemberPicker.jsx`, `PreNopTriageWizard.jsx` | `frontend/src/features/nop-onboarding/components/` |
| `nopTerminology.js`, `useNopDraft.js`, `NopOnboardingPage.jsx` | `frontend/src/features/nop-onboarding/` (`constants/`, `hooks/`, `pages/`) |
| `UserApprovalForm.jsx`, `AdminMfoPlanPage.jsx` | `frontend/src/features/admin/components/`, `frontend/src/pages/` |
| `MyMfoPlans.jsx`, `ProvisionalTreeEditorModal.jsx`, `MfoReviewForm.jsx`, `MfoHistoryChain.jsx` | `frontend/src/features/mfo/components/` |

| ID | Mức độ | Pha | Trạng thái | File:line chính | Ghi chú |
| :--- | :---: | :---: | :---: | :--- | :--- |
| **CODE-GAP-01** | Cao | 0 | **BUG/PARTIAL** | `FtbdAccordionBoard.jsx:389-400,1452-1472,1519-1530`; `UserApprovalForm.jsx:633-634,1133,1187`; `nopTerminology.js:119-128`; `useNopDraft.js:101-106`; `NopAnchorMemberPicker.jsx:47-59` | Sửa 2 component chính nhưng bỏ sót danh sách lựa chọn, bộ tạo payload nháp và bộ chọn thành viên. Nhãn hiển thị mâu thuẫn với vai trò được lưu. |
| **CODE-GAP-02** | Cao | 0 | **BUG/PARTIAL** | `auth.controller.js:625-669`; `membership.controller.js:164-194`; `auth.service.js:3638-3688`; `membership.service.js:785-795,1225-1275` | Đã thêm xử lý và lưu `mfo_flow_id` trong transaction duyệt, nhưng controller không chuyển tiếp quyết định của Admin; luồng Multi-Home lỗi và chưa dùng `nopHandoff.service.js`. |
| **CODE-GAP-03** | Cao | 0 | **PASS** | `mfoResultProcess.definition.js:1,105-118`; `mfo.payload.js:387-391` | Khôi phục ngoại lệ Cửa 2 cho `UNANCHORED_5L` dựa trên `mfo_flow_id` đã lưu. |
| **CODE-GAP-04** | Cao | 0 | **PARTIAL** | `nopHandoff.service.js:49,157`; `spafMapper.service.js:235`; `legacyToSpafAdapter.js:34,50,64`; `mfo.payload.js:365-378` | Đã bỏ fallback tại 4 vị trí chính; adapter dữ liệu cũ vẫn gán mặc định `ANC-0` ở 2 nhánh. |
| **CODE-GAP-05** | Cao | 0 | **PARTIAL** | `provisional-tree.controller.js:19,31,42,54,65,77,90,103,116`; `provisional-tree.routes.js:19-33`; `Backend/src/modules/governance/authority-scope.service.js` | Controller đã ưu tiên `activeTenantId`; routes chưa gắn ALS và chưa khôi phục `withActiveTenantContext`. |
| **CODE-GAP-06** | Cao | 0 | **PARTIAL** | `mfo.controller.js:43,55-59,594-598,622-627`; `mfo.ledger.js:18`; `Backend/src/modules/members/member.controller.js:251`; `Backend/src/modules/genealogy/entity-resolution.controller.js:177-184,243`; `Backend/src/modules/tenants/tenant.routes.js:33` | Chỉ sửa 2 vị trí; còn nhiều nơi ưu tiên tenant từ client hoặc tenant cũ. |
| **CODE-GAP-07** | Cao | 1 | **BUG/PARTIAL** | `Backend/src/middlewares/heavyWriteTenantGuard.middleware.js:7-28`; `frontend/src/lib/apiClient.js:52-71` | Middleware chưa gắn vào route nào; FE lấy tenant từ chính JWT đang gửi nên header không phản ánh tenant mà tab đang hiển thị. |
| **CODE-GAP-08** | Cao | 2 | **PARTIAL** | `auth.service.js:4638-4683,4975-5015`; `FtbdAccordionBoard.jsx:2031-2033` | Trả lại chỉ cần ghi chú chung, chưa bắt buộc bút phê theo mục; nộp lại chưa bắt buộc giải trình từng mục. |
| **CODE-GAP-09** | Cao | 2 | **BUG/PARTIAL** | `mfo.history.js:53-58`; `AdminMfoPlanPage.jsx:531-543`; `mfoPlanProcess.definition.js:122-149` | Đã lưu `requester_item_replies` nhưng thiếu UI; Cửa 2 luôn gửi yêu cầu trả lại không kèm `review_scs`; thiếu guard Fail-Closed. |
| **CODE-GAP-10** | Cao | 1 | **PARTIAL** | `CommunicationHook.js:35,39,176-180`; `auth.service.js:3993`; `membership.service.js:1493`; `Backend/src/modules/onboarding/onboardingApprovalGuard.service.js:102`; `Backend/src/jobs/onboardingExpire.worker.js:168` | Đã thêm sự kiện trả lại Cửa 2 và `target_name`, nhưng cả hai sự kiện trả lại vẫn ánh xạ sang thông báo từ chối; thông báo trực tiếp chưa chuyển sang Orchestrator. |
| **CODE-GAP-11** | Trung bình | 1 | **PASS** | `mfo.gate2.js:540-547,780-782`; `mfoPlanProcess.definition.js:139-148` | `mfo.gate2.js` đã bỏ mặc định `1` và trả HTTP 422 `GRANTED_GENERATION_REQUIRED`. Xem lưu ý bổ sung tại Mục 3.6 về các đường khác. |
| **CODE-GAP-12** | Trung bình | 1 | **MISSING** | `mfoPlanProcess.definition.js:170-264` (audit tại `:244-262`) | Nhánh `CLAN_SETUP` tự động vượt Cửa 1 vẫn chỉ ghi audit, chưa có ghi BPL tường minh trong nhánh này. |
| **CODE-GAP-13** | Trung bình | 2 | **MISSING** | `auth.service.js:4658`; `Backend/src/jobs/onboardingExpire.worker.js:1-14,61-63` | Vẫn ghi `revision_deadline_at` (+72h) nhưng chưa có worker chuyển `NEEDS_REVISION` quá 72h sang `SOFT_REJECTED`. Worker hiện có xử lý hết hạn 30 ngày sang `EXPIRED`. |
| **CODE-GAP-14** | Trung bình | 2 | **PARTIAL** | `NopOnboardingPage.jsx:370-371` | Đã nạp `revisionHistory` vào dữ liệu khởi tạo nhưng chưa có component nào hiển thị cho EU. |
| **CODE-GAP-15** | Trung bình | 1 | **PARTIAL** | `mfoPlanProcess.definition.js:114-117` | Elder/Trưởng chi đã được trả lại và từ chối tại Cửa 1; `START_REVIEW` vẫn chỉ dành cho `CLAN_ADMIN`, `SYSTEM_ADMIN`. |
| **CODE-GAP-16** | Trung bình | 2 | **MISSING** | `provisional-tree.service.js:345` | Cụm dự bị vẫn chỉ được nộp lại từ `DRAFT` hoặc `REJECTED`; chưa có vòng sửa `NEEDS_REVISION`. Song song tồn tại mô hình `UNANCHORED_5L`. |
| **CODE-GAP-17** | Trung bình | 1 | **PASS** | `mfo.ledger.js:28-31,45-48,86` | BPL tách `case_correlation_id` khỏi `correlation_id` của hành động và vẫn bắt buộc transaction. |
| **CODE-GAP-18** | Trung bình | 3 | **MISSING** | `AdminMfoPlanPage.jsx:81`; `ProvisionalTreeEditorModal.jsx:224-339`; `MyMfoPlans.jsx:314,320,395` | Không sửa các vị trí chữ nhỏ dưới 14px và nút dưới 44px ghi nhận trước đó; `ProvisionalTreeEditorModal.jsx` chưa có `AudioHelpButton`. |
| **CODE-GAP-19** | Thấp | 3 | **PARTIAL** | `.gitignore`; 414 file `.bak_*` đã xóa | Đã xóa toàn bộ 414 file, còn 0 file; chưa thêm `*.bak*` vào `.gitignore`. |
| **CODE-GAP-20** | Thấp | 3 | **PARTIAL** | `Backend/src/tests/nomp-phase0-3-regression.test.js:10-88` | Có thêm file test mới gồm 6 test, nhưng chưa khôi phục 2 bộ test hồi quy đã xóa. |
| **CODE-GAP-21** | Thấp | 3 | **MISSING** | `mfo.gate2.js:424` | Vẫn còn `console.info('[GATE2_DEBUG]', ...)`. |
| **CODE-GAP-22** | Thấp | 3 | **MISSING** | `nopHandoff.service.js:389`; `spafMapper.service.js:125,191`; `legacyToSpafAdapter.js:166`; `UserApprovalForm.jsx:1261` | Vẫn lệch `child_type` giữa `BIOLOGICAL` và `CON_DE`. |

---

## 3. Chi tiết các điểm đã triển khai đúng (PASS và gần PASS)

### 3.1. CODE-GAP-03 — G-03: Cửa 2 cho `UNANCHORED_5L`

- `Backend/src/modules/mfo/definitions/mfoResultProcess.definition.js:1` import `readPersistedMfoFlowId`.
- Tại `:105-107`, file khôi phục điều kiện `isUnanchored5LFlow = lotMode === 'UNANCHORED' && readPersistedMfoFlowId(currentPayload) === 'UNANCHORED_5L'`. Hồ sơ này được duyệt Cửa 2 mà không bắt buộc `resolvedAnchorMemberId`.
- Tại `:108-118`, lô `UNANCHORED` còn lại vẫn bị chặn nếu thiếu điểm neo. `mfo.payload.js:387-391` chỉ đọc giá trị đã lưu, không suy diễn lại.

### 3.2. CODE-GAP-11 — `granted_generation`

- `Backend/src/modules/mfo/mfo.gate2.js:540-547`: bỏ `Number(rootPayload.granted_generation || 1)`. Khi lô chưa neo thiếu đời hợp lệ, hệ thống báo lỗi HTTP 422 `GRANTED_GENERATION_REQUIRED`.
- `mfo.gate2.js:780-782`: phép tính đời cho nút con bỏ `?? 1` và báo cùng lỗi khi không có đời gốc hợp lệ.
- `mfoPlanProcess.definition.js:139-148`: Cửa 1 vẫn yêu cầu `granted_generation` là số nguyên ≥ 1 khi phê duyệt khung.

### 3.3. CODE-GAP-17 — Correlation trên Business Ledger

- `Backend/src/modules/mfo/mfo.ledger.js:45-48`: lưu `ticket.correlation_id` thành `caseCorrelationId`; `correlation_id` của bản ghi lấy `payload.correlation_id` hoặc sinh mới bằng `crypto.randomUUID()`.
- `mfo.ledger.js:86`: ghi `case_correlation_id` trong `payload` JSON, không cần thêm cột Prisma.
- `mfo.ledger.js:28-31`: `mfoWriteBpl` tiếp tục bắt buộc chạy trong transaction; `:18` ưu tiên `activeTenantId`.
- Lưu ý theo dõi: nếu bên gọi truyền vào `payload.correlation_id` một mã cấp hồ sơ thì mã đó vẫn được dùng lại; nên đưa trường hợp này vào test hồi quy SRPF.

### 3.4. CODE-GAP-19 — Dọn file sao lưu (gần PASS)

- Đã xóa **414/414** file `.bak_*` khỏi git; hiện còn 0 file. Chỉ còn thiếu quy tắc `*.bak*` trong `.gitignore`.

### 3.5. G-12 và các phần đã sửa đúng trong những Gap chưa đóng

- **G-12:** `mfo.service.js:1118-1120,1512-1514` tiếp tục dùng `plan_ok`, `result_submitted`, `result_ok`. Máy trạng thái cốt lõi của MFO không thay đổi so với `94079c1`.
- **G-01:** BE `mfo.payload.js:321-337` giữ đúng toàn bộ bảng ANC-0..4 và ANC-ROOT. `PreNopTriageWizard.jsx:607-616` gợi ý đúng `vo_chong` → `ANC-2`.
- **G-02:** `auth.service.js:3638-3682` và `membership.service.js:1225-1269` đã có khối xử lý trong transaction, ghi `mfo_flow_id` và `nop_handoff` vào `onboarding_cases.metadata`.
- **Tenant:** `mfo.controller.js:43`, `mfo.ledger.js:18` và các handler trong `provisional-tree.controller.js` đã ưu tiên `activeTenantId`.
- **NOP:** `auth.service.js:4644-4683` giờ ghi `revision_history[]` và `revision_deadline_at` cả khi Admin chỉ nhập ghi chú chung.

### 3.6. Lưu ý bổ sung khi đối chiếu lại để xuất báo cáo

Khi kiểm tra lại một số dòng mã để viết báo cáo này, phát hiện thêm các điểm sau. Bảng tổng hợp giữ phân loại của lần review ban đầu; các điểm này cần được xử lý trước khi đóng Gap tương ứng.

1. **CODE-GAP-11:** Ngoài `mfo.gate2.js`, vẫn còn mặc định `granted_generation = 1` tại `mfo.controller.js:199,223` và tại nhánh `CLAN_SETUP` `mfoPlanProcess.definition.js:199`. Khối handoff mới cũng chưa chuyển `granted_generation` từ NOP sang MFO.
2. **CODE-GAP-02:** Cả hai service truyền `caseMeta?.rap_seed` và `nextSpaf` vào `resolveMfoFlowFromNop` (`auth.service.js:3658`, `membership.service.js:1245`). `mfo.payload.js:365-371` ưu tiên `seed` trước `spaf`. Vì vậy, ngay cả sau khi controller truyền được lệnh hạ cấp, nếu `rap_seed` còn giữ anchor cũ thì luồng được xác định vẫn có thể không phải `UNANCHORED_5L`. Cần cập nhật đồng bộ cả `rap_seed`.
3. **CODE-GAP-18:** `AdminMfoPlanPage.jsx:52,590` đã có sẵn `AudioHelpButton`; màn hình còn thiếu là `ProvisionalTreeEditorModal.jsx`.

---

## 4. Chi tiết 4 lỗi nghiêm trọng còn lại (BUG/PARTIAL)

### 4.1. CODE-GAP-01 (Cao) — G-01: FE còn 3 file đảo ANC-2 / ANC-3

- Đã sửa đúng:
  - `FtbdAccordionBoard.jsx:387-401`, `:1459-1466`, `:1519-1534`: `ANC-2` → `VO_CHONG`, `ANC-3` → `CHA`/`ME`.
  - `UserApprovalForm.jsx:633-634,1133,1185-1187`: nhãn tóm tắt và vai trò mặc định đã khớp Baseline.
- Chưa sửa:
  - `frontend/src/features/nop-onboarding/constants/nopTerminology.js:119-128`: `ANCHOR_LEVEL_OPTIONS` vẫn gắn `ANC-2` với "Nối dưới Cha hoặc Mẹ đã có trên cây gia phả" và `ANC-3` với "Nối qua Vợ hoặc Chồng đã có trên cây gia phả".
  - `frontend/src/features/nop-onboarding/hooks/useNopDraft.js:101-106`: vẫn sinh `declaredAnchorRole = 'VO_CHONG'` khi `effectiveAnchorLevel === 'ANC-3'`.
  - `frontend/src/features/nop-onboarding/components/NopAnchorMemberPicker.jsx:47-59`: nội dung tìm kiếm vẫn là `ANC-2` = Cha/Mẹ, `ANC-3` = Vợ/Chồng; chú thích đầu file `:8` cũng còn đảo.
- **Tác động:** `FtbdAccordionBoard.jsx:1452` render nút từ `ANCHOR_LEVEL_OPTIONS`. Người dùng bấm "Nối dưới Cha hoặc Mẹ" nhưng code chọn `ANC-2` và gán `VO_CHONG` (`:1459-1461`). BE sau đó định tuyến `ANC-2` thành `SPOUSE_ANCHOR` (`mfo.payload.js:333`), gây sai quan hệ phả hệ.
- **Khắc phục:** Đồng bộ 3 file còn lại; thêm test đối chiếu nhãn FE với bảng BE; rà dữ liệu cũ bằng truy vấn chỉ đọc để phát hiện hồ sơ có `declared_anchor_role` không khớp `anchor_type`.

### 4.2. CODE-GAP-02 (Cao) — G-02: Controller không truyền tham số và `ReferenceError` bị nuốt

- **Controller chưa nối:** `auth.controller.js:625-669` (`processApproval`) và `membership.controller.js:164-194` (`approveCase`) không lấy `anchorResolutionStatus` và `approvedAnchorMemberId` từ `req.body`, nên không chuyển xuống service. Luồng duyệt Admin bình thường không thể kích hoạt hạ cấp về ANC-0.
- **Multi-Home:** `membership.service.js:785-795` khai báo tham số của `approveMultiHomeCase` mà không có hai biến trên. Dòng `:1228` đọc `anchorResolutionStatus` → ném `ReferenceError: anchorResolutionStatus is not defined`.
- **Nuốt lỗi:** `membership.service.js:1270-1275` và `auth.service.js:3683-3688` chỉ ném lại `INVALID_NOP_ANCHOR_LEVEL`; mọi lỗi khác, kể cả lỗi ghi DB, chỉ ghi `console.warn('[W0.2_HANDOFF_WARN]')`. Vì vậy hồ sơ Multi-Home vẫn có thể được duyệt nhưng không lưu `mfo_flow_id`.
- **Thiếu hồ sơ:** `auth.service.js:3677-3682` và `membership.service.js:1264-1269` bỏ qua việc lưu nếu không có `openCase?.id`, không báo lỗi.
- **Cửa hứng:** Cả hai service chỉ gọi `resolveMfoFlowFromNop` của `mfo.payload.js`. `nopHandoff.service.js` vẫn chỉ được import bởi `Backend/src/tests/nop-slice2-integration.test.js:30`. Do đó chưa nối đầy đủ việc tạo seed `MFO_BOOTSTRAP_SEED` và cơ chế idempotency của cửa hứng vào luồng duyệt production.
- **Ưu tiên seed:** Xem Mục 3.6, điểm 2.
- **Tác động:** Vi phạm G-02 và Fail-Closed; làm mất tính liên tục NOP → Handoff → MFO và ảnh hưởng khả năng sử dụng ngoại lệ G-03 ở Cửa 2.
- **Khắc phục:** Chuyển tiếp hai tham số từ cả hai controller, khai báo chúng trong `approveMultiHomeCase`, đồng bộ `rap_seed`, nối cửa hứng có idempotency, và ném lại lỗi để rollback transaction.

### 4.3. CODE-GAP-07 (Cao) — Heavy-Write Guard chưa gắn và FE tự vô hiệu hóa

- `Backend/src/middlewares/heavyWriteTenantGuard.middleware.js:18-25` trả HTTP 409 `TENANT_CONTEXT_MISMATCH` khi header khác JWT. Tuy nhiên middleware chỉ được gọi trong `Backend/src/tests/nomp-phase0-3-regression.test.js:37-38`; **không route nào** của NOP approve, MFO, provisional-trees hay member mutations sử dụng nó.
- Middleware `:12-15` cho đi tiếp khi request **thiếu** header `X-Active-Tenant-Id`, chưa Fail-Closed.
- `frontend/src/lib/apiClient.js:54-70` đặt header `X-Active-Tenant-Id` bằng cách giải mã chính `token` được gửi trong `Authorization`. Nếu tab khác đổi tenant và cập nhật token dùng chung, tab cũ sẽ gửi cả token lẫn header của tenant mới. Hai giá trị khớp nhau và BE không phát hiện được thao tác ghi nhầm dòng họ.
- **Khắc phục:** Gắn middleware sau xác thực trên mọi route ghi trọng yếu; từ chối request thiếu header đối với các thao tác này; FE lấy header từ tenant mà tab hiện tại đang hiển thị (state/store theo tab), độc lập với JWT gửi kèm.

### 4.4. CODE-GAP-09 (Cao) — MFO: `review_scs` là code chết, thiếu phản hồi từng mục

- `frontend/src/pages/AdminMfoPlanPage.jsx:535-543`: `handleReturnResultGate2` dùng biểu thức `typeof reviewItems !== 'undefined' ? reviewItems : null`. Biến `reviewItems` không được khai báo trong file, nên `reviewScs` luôn là `[]` và yêu cầu trả lại Cửa 2 vẫn chỉ gửi `reason`, `note`. Trong khi đó Cửa 1 đã gửi `review_scs` thật (`:424,448`).
- `Backend/src/modules/mfo/mfo.history.js:53-58` lưu `requester_item_replies`, mặc định `{}`. Không tìm thấy chỗ nào trong `frontend/src` nhập hoặc hiển thị trường này.
- `Backend/src/modules/mfo/definitions/mfoPlanProcess.definition.js:122-149`: `entryCondition` chỉ kiểm tra `SUBMIT` và `APPROVE`, không có điều kiện Fail-Closed cho `RETURN_FOR_REVISION` hoặc cho việc nộp lại thiếu phản hồi.
- **Tác động:** Người nộp không biết cần sửa từng mục ở Cửa 2 và người thẩm định không có giải trình theo từng mục để đối chiếu.
- **Khắc phục:** Dùng state bút phê thật cho Cửa 2; thêm UI phản hồi và hiển thị trong `OpMfoWorkbenchPage.jsx`, `MfoReviewForm.jsx`, `MfoHistoryChain.jsx`; thêm guard BE cho cả hai cửa.

---

## 5. Tổng hợp 9 điểm PARTIAL và 6 điểm MISSING

### 5.1. PARTIAL (9)

| ID | Phần đã làm | Phần còn thiếu / cần chỉnh |
| :--- | :--- | :--- |
| **CODE-GAP-04** (Cao) | Bỏ fallback `ANC-0` tại `nopHandoff.service.js:49,157`, `spafMapper.service.js:235`, `legacyToSpafAdapter.js:34`. `mfo.payload.js:373-378` báo `INVALID_NOP_ANCHOR_LEVEL` khi thiếu hoặc sai anchor. | `legacyToSpafAdapter.js:50` (khai hộ không có `primary_member_id`) và `:64` (nhánh mặc định cuối) vẫn tự gán `ANC-0`. |
| **CODE-GAP-05** (Cao) | `provisional-tree.controller.js` ưu tiên `req.user?.activeTenantId` trong các handler. | `provisional-tree.routes.js:19-33` chỉ dùng `verifyToken`, chưa có `runWithTenantContext` và chưa gán `req.tenantId`. `authority-scope.service.js` vẫn không có `withActiveTenantContext`. Chưa khôi phục hoàn toàn S0.1. |
| **CODE-GAP-06** (Cao) | `mfo.controller.js:43` và `mfo.ledger.js:18` ưu tiên `activeTenantId`. | `mfo.controller.js:55-59` (`getSeedContext`), `:594-598` (`setUnanchoredGrant`), `:622-627` (`getMyUnanchoredGrantStatus`) vẫn lấy tenant từ query/body trước JWT. `member.controller.js:251` ưu tiên `req.user.tenant_id`; `entity-resolution.controller.js:177-180` lấy tenant từ client và `:243` chỉ dùng `req.user.tenant_id`; `tenant.routes.js:33` không xét `activeTenantId`. |
| **CODE-GAP-08** (Cao) | `auth.service.js:4639-4643` trả HTTP 400 nếu không có cả bút phê lẫn ghi chú chung; `:4644-4683` ghi lịch sử mỗi vòng. | Kế hoạch W2.1 yêu cầu **bắt buộc bút phê theo mục**, nhưng code hiện vẫn cho trả lại chỉ bằng `finalReason`. `auth.service.js:4975-5015` lưu `guest_section_replies` mà không kiểm tra đủ từng mục; `FtbdAccordionBoard.jsx:2032-2033` gửi dữ liệu như hiện có, chưa chặn Fail-Closed. |
| **CODE-GAP-10** (Cao) | `CommunicationHook.js:39` thêm `MFO_RESULT_RETURN_FOR_REVISION`; `:178` thêm `target_name`. | `:35` vẫn map `MFO_PLAN_RETURN_FOR_REVISION` → `MFO_PLAN_REJECTED`; `:39` map `MFO_RESULT_RETURN_FOR_REVISION` → `MFO_RESULT_REJECTED`. Khóa `srpf_event` lặp tại `:177,179` (không đổi hành vi vì cùng giá trị). `target_name` được lấy lúc phát thông báo, chưa lưu snapshot bất biến. Vẫn ghi trực tiếp `notifications.create` tại `auth.service.js:3993`, `membership.service.js:1493`, `onboardingApprovalGuard.service.js:102`, `onboardingExpire.worker.js:168`. |
| **CODE-GAP-14** (Trung bình) | `NopOnboardingPage.jsx:370-371` nạp `meta.revision_history` vào `revisionHistory`. | Không component FE nào đọc `revisionHistory`, nên EU vẫn không xem được các vòng trước; chưa khóa nút nộp khi tải lịch sử thất bại. |
| **CODE-GAP-15** (Trung bình) | `mfoPlanProcess.definition.js:115,117` mở `RETURN_FOR_REVISION` và `REJECT` cho `ELDER`, `BRANCH_HEAD`, `TRUONG_HO`, `TRUONG_TOC`, `TRUONG_NGANH`, `TRUONG_CHI`. | `:114` `START_REVIEW` vẫn chỉ cho `CLAN_ADMIN`, `SYSTEM_ADMIN`. |
| **CODE-GAP-19** (Thấp) | Xóa 414/414 file `.bak_*`. | `.gitignore` chưa có `*.bak*`, nên file sao lưu có thể bị commit lại. |
| **CODE-GAP-20** (Thấp) | Thêm `Backend/src/tests/nomp-phase0-3-regression.test.js` (6 test, đều đạt). | Chưa khôi phục `amend-mfo-2026-02-nop-handoff-gate.test.js` và `provisional-trees-tenant-context.test.js`. Test mới không kiểm tra việc nối controller, route và UI. |

### 5.2. MISSING (6)

| ID | Hiện trạng | Yêu cầu cần bổ sung |
| :--- | :--- | :--- |
| **CODE-GAP-12** (Trung bình) | `mfoPlanProcess.definition.js:170-264` tự động chuyển `CLAN_SETUP` sang `UNDER_REVIEW` với `plan_ok = true`; `:244-262` chỉ có `audit.create`, và chỉ khi `audit` tồn tại. | Ghi BPL tường minh trong cùng transaction cho sự kiện tự động vượt Cửa 1. |
| **CODE-GAP-13** (Trung bình) | Chưa có `Backend/src/jobs/nopRevisionExpire.worker.js`. Worker `onboardingExpire.worker.js` xử lý hết hạn sau 30 ngày, không theo `revision_deadline_at`. | Worker định kỳ chuyển `NEEDS_REVISION` quá 72 giờ sang `SOFT_REJECTED`, kèm BPL và thông báo qua Orchestrator sau commit. |
| **CODE-GAP-16** (Trung bình) | `provisional-tree.service.js:345` chỉ cho nộp `provisional_trees` từ `DRAFT`/`REJECTED`. | Thêm trạng thái hoặc vòng sửa chuẩn cho `provisional_trees` và làm rõ quan hệ với `UNANCHORED_5L`. |
| **CODE-GAP-18** (Trung bình) | Còn chữ 10–11px tại `AdminMfoPlanPage.jsx:81`, `frontend/src/pages/OpMfoPlanPage.jsx:1903,1918,1923`, `MyMfoPlans.jsx:314,320,395`, `ProvisionalTreeEditorModal.jsx:224-339`, `MfoReviewForm.jsx:257`, `MfoHistoryChain.jsx:299`; nút `px-2 py-0.5` tại `ProvisionalTreeEditorModal.jsx:314,326`. | Nâng chữ lên tối thiểu 14px, nút tối thiểu 44px (NOP ≥ 52px), thêm `AudioHelpButton` cho `ProvisionalTreeEditorModal.jsx`. |
| **CODE-GAP-21** (Thấp) | `mfo.gate2.js:424` còn `console.info('[GATE2_DEBUG]', ...)`. | Xóa hoặc chuyển sang structured logger mức `debug`. |
| **CODE-GAP-22** (Thấp) | `nopHandoff.service.js:389`, `spafMapper.service.js:125,191` dùng `BIOLOGICAL`; `legacyToSpafAdapter.js:166` dùng `CON_DE`; `UserApprovalForm.jsx:1261` không có nhãn cho `BIOLOGICAL`. | Chuẩn hóa enum và ánh xạ giá trị cũ để FE hiển thị đúng. |

---

## 6. Kết quả kiểm tra cú pháp và chạy test thực tế

Các kết quả dưới đây được ghi nhận trong lần review commit `c0aa98b`. Test Backend chạy với `NODE_PATH=/workspace/cmcodes-deps/node_modules node --test ...`.

| Hạng mục | Kết quả | Ghi chú |
| :--- | :---: | :--- |
| **Kiểm tra cú pháp `node -c`** trên 15 file BE đã sửa hoặc thêm mới | **PASS 15/15** | Kiểm tra cú pháp không phát hiện biến chưa khai báo khi chạy, như lỗi tại `membership.service.js:1228`. |
| `Backend/src/tests/nomp-phase0-3-regression.test.js` | **PASS 6/6** | 2 test chạy hàm trực tiếp: G-01 (`:10-16`, chỉ BE) và W1.1 (`:37`, gọi middleware cô lập). 4 test còn lại (G-02, G-03, W1.2, W1.3) chỉ đối chiếu regex trên nội dung file nguồn. |
| `Backend/src/tests/nop-slice2-integration.test.js` | **PASS** — 5/5 kịch bản | Node runner tính là 1 test đạt, bên trong có 5 kịch bản PASS. |
| `Backend/src/tests/nop-frontend-audit.test.js` | **FAIL 0/1** | `ENOENT`: tìm thư mục cũ `FrontEnd/gia-pha-frontend/src/features/nop-onboarding`; đường dẫn hiện tại là `frontend/src/features/nop-onboarding`. |
| `Backend/src/tests/amend-mfo-2026-02-nop-handoff-gate.test.js` | **MISSING** | Chưa khôi phục, không chạy được. |
| `Backend/src/tests/provisional-trees-tenant-context.test.js` | **MISSING** | Chưa khôi phục, không chạy được. |

- Tổng theo Node test runner cho 3 file đã chạy: **8 test, 7 đạt, 1 lỗi**. Nếu đếm riêng 5 kịch bản của `nop-slice2-integration.test.js`: **12 kiểm tra, 11 đạt, 1 lỗi**.
- **Đính chính:** Báo cáo review trước đó ghi 5/6 test mới là kiểm tra regex tĩnh. Kiểm tra lại file test cho thấy đúng là **4/6** tĩnh và **2/6** chạy hàm. Kết luận không đổi: bộ test này bỏ lọt cả 4 lỗi nghiêm trọng vì không chạy qua controller, route và giao diện.
- Các bộ test trong `Backend/src/tests/mfo-er/` không được chạy trong lần review này; chưa thực hiện kiểm thử giao diện trên trình duyệt.

---

## 7. Đề xuất các bước tiếp theo

### Ưu tiên 1 — Phase 0 blockers (điều kiện trước khi deploy)

1. **CODE-GAP-01:** Sửa `nopTerminology.js:119-128`, `useNopDraft.js:101-106`, `NopAnchorMemberPicker.jsx:8,47-59`. Chạy kiểm tra chỉ đọc trên dữ liệu hiện có để tìm hồ sơ cũ bị đảo ANC-2/ANC-3 trước khi quyết định migration.
2. **CODE-GAP-02:** Chuyển tiếp `anchorResolutionStatus` và `approvedAnchorMemberId` từ `auth.controller.js` và `membership.controller.js`; khai báo hai tham số trong `approveMultiHomeCase`; đồng bộ `rap_seed` khi hạ cấp; rollback transaction với mọi lỗi handoff; nối cửa hứng và kiểm tra idempotency. Rà các hồ sơ đã duyệt nhưng thiếu `mfo_flow_id`.
3. **CODE-GAP-04:** Bỏ hoặc giới hạn hai nhánh mặc định `ANC-0` còn lại tại `legacyToSpafAdapter.js:50,64`.
4. **CODE-GAP-05, 06:** Khôi phục ALS và `req.tenantId` cho `provisional-tree.routes.js`, khôi phục `withActiveTenantContext`; lấy tenant từ `activeTenantId` tại mọi điểm còn lệch trong `mfo.controller.js`, `member.controller.js`, `entity-resolution.controller.js`, `tenant.routes.js`.
5. Viết test runtime đi từ controller → service cho G-01, G-02, G-03 và S0.1 trước khi chuyển pha.

### Ưu tiên 2 — Phase 1

1. **CODE-GAP-07:** Gắn `heavyWriteTenantGuard` vào các route ghi trọng yếu, từ chối request thiếu header, và lấy header FE từ tenant của tab hiện tại.
2. **CODE-GAP-10:** Tách sự kiện trả lại để sửa khỏi sự kiện từ chối, bỏ khóa trùng, lưu snapshot `target_name`, chuyển 4 lời gọi `notifications.create` sang Communication Orchestrator chạy sau commit.
3. **CODE-GAP-11, 12, 15, 17:** Xử lý các mặc định `granted_generation` còn lại và nối giá trị này từ NOP; ghi BPL cho `CLAN_SETUP`; mở `START_REVIEW` cho Elder/Trưởng chi; kiểm thử tính duy nhất của correlation theo từng hành động.

### Ưu tiên 3 — Phase 2

1. **CODE-GAP-08, 14:** Bắt buộc bút phê theo mục khi trả lại và đủ `guest_section_replies` khi nộp lại ở cả BE và FE; hiển thị toàn bộ `revisionHistory[]` cho EU.
2. **CODE-GAP-09:** Thay `reviewItems` bằng dữ liệu bút phê thật ở Cửa 2; thêm UI và guard cho `requester_item_replies` và `RETURN_FOR_REVISION`.
3. **CODE-GAP-13, 16:** Tạo worker SLA 72 giờ → `SOFT_REJECTED`; bổ sung vòng sửa cho `provisional_trees`.

### Ưu tiên 4 — Phase 3 và test hồi quy

1. **CODE-GAP-18:** Sửa cỡ chữ, vùng chạm và bổ sung hỗ trợ giọng nói còn thiếu.
2. **CODE-GAP-19, 21, 22:** Thêm `*.bak*` vào `.gitignore`, gỡ `GATE2_DEBUG`, đồng bộ `child_type`.
3. **CODE-GAP-20:** Khôi phục hai bộ test đã xóa, sửa đường dẫn trong `nop-frontend-audit.test.js`, thay các test regex bằng test runtime, và gắn toàn bộ vào CI. Tách việc sửa lỗi thành các PR theo từng pha để dễ rollback.

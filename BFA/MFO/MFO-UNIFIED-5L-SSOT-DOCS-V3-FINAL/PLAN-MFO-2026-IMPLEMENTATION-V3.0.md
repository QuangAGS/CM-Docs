# Kế hoạch Triển khai Chi tiết Kiến trúc Single 5L Pipeline & Adaptive Two-Gate Governance (`PLAN-MFO-2026-IMPLEMENTATION-V3.0`)

**Mã tài liệu:** `PLAN-MFO-2026-IMPLEMENTATION-V3.0`  
**Ngày phát hành:** 2026-11-29  
**Phiên bản:** 3.0 (Final Execution Baseline)  
**Trạng thái tài liệu:** **APPROVED FOR EXECUTION** — Kế hoạch triển khai chính thức cho Backend (`gia-pha-backend`), Frontend (`gia-pha-frontend`), Database & QA  
**Tài liệu SSOT tham chiếu (Frozen):**
1. `PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` (Quy trình Nghiệp vụ & Swimlane BPMN 2.0)
2. `PLAN-MFO-2026-SCREEN-DESIGN-V2.3.md` (Thiết kế Chuỗi Màn hình & Wireframes)
3. `AMEND-MFO-2026-01-UNIFIED-5L-SPEC-V3.2.md` (Đặc tả Kiến trúc Dữ liệu, Migration & Hợp đồng API)
4. `AMEND-MFO-2026-02-ENTITY-RESOLUTION-2.2-Final-Frozen.md` (Động cơ Entity Resolution & Bảo toàn Assertions)
5. `Rule applied to AI.md` (Bộ Quy tắc QX: Q1–Q4)  

---

## Mục lục & Chỉ mục Tra cứu (Document Index)

* **0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)**
  * 0.1 Bảng Từ viết tắt (Acronyms)
  * 0.2 Định nghĩa Thuật ngữ Kỹ thuật & Thực thi (Definitions)
* **1. Bối cảnh & Mục tiêu Triển khai (Business & Technical Context)**
  * 1.1 Kết quả Khảo sát Hiện trạng SSOT (`gia-pha-backend` & `gia-pha-frontend`)
  * 1.2 Ma trận Phân loại Thành phần: Giữ nguyên / Mở rộng / Deprecate
* **2. Thiết kế Chi tiết 5 Điểm Chốt Kỹ thuật (Technical Resolution of Audit Findings)**
  * 2.1 Quy trình Kiểm kê Dữ liệu & Migrate An toàn `small_trees` (Staging-First & Backup)
  * 2.2 Schema Namespace Chuẩn cho `UNANCHORED_GRANT` (Tránh xung đột `user_member_links`)
  * 2.3 Định nghĩa Tầng Xử lý `Adaptive Auto-Advance` (Backend Single Source of Truth)
  * 2.4 Mở rộng `Early DFS Cycle Check` trong `topology.guard.js`
  * 2.5 Bộ Kịch bản Kiểm thử Hết hạn Grant (`DRAFT` vs `SUBMITTED_*`)
* **3. Sơ đồ Lộ trình & Phụ thuộc Giữa Các Gói Việc (Execution Dependency Graph)**
* **4. Kế hoạch Triển khai Chi tiết Theo 4 Lát cắt (Work Packages WP-U5L-01 $\rightarrow$ WP-U5L-04)**
  * 4.1 Lát 1 (`WP-U5L-01`): Khảo sát Volume, Backup, Migrate `small_trees` & Nền tảng `UNANCHORED_GRANT`
  * 4.2 Lát 2 (`WP-U5L-02`): Nâng cấp Single 5L Pipeline, `Early DFS Cycle Check`, `Adaptive Auto-Advance` & `Entity Resolution` (Backend)
  * 4.3 Lát 3 (`WP-U5L-03`): Hợp nhất Giao diện Adaptive 5L Builder, `Member Reuse Alert` & Điều hướng (Frontend)
  * 4.4 Lát 4 (`WP-U5L-04`): Kiểm thử Tự động, Diễn tập Staging & Nghiệm thu (QA Gates `QA-V3-01` $\rightarrow$ `QA-V3-09`)
* **5. Kế hoạch Kiểm soát Rủi ro & Rollback (Risk Management & Rollback Plan)**
* **6. Checklist Nghiệm thu Bàn giao Theo Quy chuẩn QX (Q1–Q4)**

---

## 0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)

### 0.1 Bảng Từ viết tắt (Acronyms)

| Từ viết tắt | Thuật ngữ đầy đủ | Ý nghĩa chuẩn trong kế hoạch triển khai |
| :--- | :--- | :--- |
| **SSOT** | Single Source of Truth | Nguồn chân lý duy nhất (Cây Chính, bộ tài liệu đóng băng V3.0 và mã nguồn đã kiểm chứng). |
| **5L** | 5-Level Window | Cửa sổ 5 đời trực hệ liên tục (`Line 0` đến `Line 4`) của một lô trình duyệt trên bảng `proposals`. |
| **SRPF** | Standardized Review Process Framework | Framework điều phối máy trạng thái Cửa 1 (`mfoPlanProcess`) & Cửa 2 (`mfoResultProcess`) hiện hành ở Backend. |
| **SMP** | Staging Member Profile | Dữ liệu hồ sơ chi tiết thành viên lưu tạm trong `proposals.payload.smp_staging_data` trước khi Cửa 2 ghi sổ. |
| **EEU** | Existing End User | Người dùng cuối đã có tài khoản và được liên kết hợp lệ vào dòng họ (`user_member_links.status = DA_DUYET`). |
| **EM** | Existing Member | Hồ sơ thành viên đã tồn tại trong Sổ Họ / trên Cây Chính (`members`). |
| **CLAN_ADMIN** | Clan Administrator | Quản trị viên dòng họ — người cấp `UNANCHORED_GRANT` và phê duyệt chính thức ở Cửa 2. |
| **ELDER / BRANCH_HEAD** | Clan Elder / Branch Head (`TRUONG_CHI`) | Bô lão / Trưởng chi — người thẩm định khung ý đồ ở Cửa 1. |
| **QX** | Quy tắc Xử lý Mã nguồn (Q1–Q4) | Bộ quy chuẩn bắt buộc: Q1 (Tiên quyết — không phỏng đoán), Q2 (Bảo tồn), Q3 (Code Format), Q4 (Bàn giao). |

### 0.2 Định nghĩa Thuật ngữ Kỹ thuật & Thực thi (Definitions)

* **Single 5L Pipeline:** Kiến trúc hợp nhất toàn bộ luồng đóng góp nhánh phả đồ (bao gồm cả lô có điểm neo `ANCHORED`, lô chưa có điểm neo `UNANCHORED` và khởi tạo dòng họ mới `CLAN_SETUP`) về duy nhất bảng `proposals`, loại bỏ vòng đời độc lập của bảng `small_trees`.
* **Adaptive Auto-Advance (`Cửa 1 -> Cửa 2`):** Cơ chế tự động chuyển trạng thái tại **tầng Backend (`mfoPlanProcess.definition.js`)** ngay trong transaction duyệt Cửa 1 (`POST /api/mfo/plans/:id/approve`): nếu `line0` và 100% các nút trong `canvas_delta` (`draft_children`, `draft_spouses`) đã có bản ghi hồ sơ hợp lệ trong `smp_staging_data` (qua hàm kiểm tra chuẩn hóa `isProposalConcretizedComplete` ở Backend), hệ thống tự động đặt `result_submitted = true` và chuyển thẳng phiếu sang hàng đợi Cửa 2 (`UNDER_REVIEW` của `MFO_RESULT`) mà người khai không cần mở lại form để nộp lần hai.
* **`UNANCHORED_GRANT`:** Bản ghi ủy quyền có thời hạn (`7` đến `30` ngày) và có hạn mức cấu hình được (`max_open_lots`, mặc định đọc từ `system_configs` = `2`) cho phép một `EEU` tạo lô 5L với `origin_member_id = NULL` (`lot_mode = 'UNANCHORED'`).
* **`Member Reuse Alert`:** Cảnh báo đối chiếu Sổ Họ khi người khai nhập tên thành viên ở bước cụ thể hóa hồ sơ, cho phép tái sử dụng `EM` đã có sẵn trên Cây Chính và gắn cờ `is_reused_existing_member = true` báo cho `CLAN_ADMIN` tại Cửa 2.

---

## 1. Bối cảnh & Mục tiêu Triển khai (Business & Technical Context)

### 1.1 Kết quả Khảo sát Hiện trạng SSOT (`gia-pha-backend` & `gia-pha-frontend`)
Qua kiểm kê trực tiếp mã nguồn thực tế (`prisma/schema.prisma`, `src/modules/mfo/*`, `src/modules/genealogy/*`, `src/modules/small-trees/*`, `src/jobs/mfoExpire.worker.js`, `src/pages/OpMfoPlanPage.jsx`, `OpMfoWorkbenchPage.jsx`, `AdminMfoPlanPage.jsx`):
1. **Lõi SRPF 2 Cửa đã vận hành ổn định trên `proposals`:** `mfoPlanProcess.definition.js` (Cửa 1) và `mfoResultProcess.definition.js` (Cửa 2) đang điều phối luồng `DRAFT -> PENDING -> APPROVED (Cửa 1) -> UNDER_REVIEW (Cửa 2) -> APPROVED (Ghi sổ)` và gọi `executeGate2DbMutation` trong `mfo.gate2.js`.
2. **Động cơ Đồ thị & Entity Resolution đã được gia cố:** `topology.guard.js` đã có `acquireTopologyLock` (`pg_advisory_xact_lock`, timeout 3s) và `wouldCreateCycleInDb` (quét mọi cạnh `ACCEPTED`); `entity-resolution.service.js` đã bảo toàn `member_generation_assertions` với tiền tố `SYS_CIT::CONFLICT_MERGE::` và ghi `business_process_logs`.
3. **Các điểm cần mở rộng để đạt chuẩn V3.0 Final:**
   * Bảng `user_member_links` trong `prisma/schema.prisma` **hiện chưa có cột `metadata Json?`** (chỉ có `claim_reason`, `proposal_id`, `role_in_tenant`...). Do đó, lưu `UNANCHORED_GRANT` cần một cột `metadata Json? @default("{}")` mới trên `user_member_links` (hoặc lưu có namespace chuẩn trên `users` / `user_member_links`) kèm schema validator chặt chẽ.
   * `mfo.draft.js` và `mfo.service.js` đang chặn cứng `if (!targetMemberId)` ở bước lưu nháp và trình Cửa 1.
   * `mfo.smp.js` đã có `normalizeStaging` kiểm tra từng item được gửi lên, nhưng **chưa có hàm backend kiểm tra độ đầy đủ 100% nút** (`isProposalConcretizedComplete`) để phục vụ cả `Adaptive Auto-Advance` ở Cửa 1 lẫn chốt chặn `INV-05` (`422 INCOMPLETE_SKELETON_NODES`) ở Cửa 2.
   * `mfoExpire.worker.js` hiện đang thu hồi các phiếu `DRAFT`, `NEEDS_REVISION`, `APPROVED` quá `expires_at` sang `WITHDRAWN`, nhưng **chưa kiểm tra hạn của `UNANCHORED_GRANT`** để tự hủy các lô `DRAFT` thuộc grant hết hạn.

### 1.2 Ma trận Phân loại Thành phần: Giữ nguyên / Mở rộng / Deprecate

| Thành phần / Module | Tệp SSOT liên quan | Quyết định | Phạm vi tác động |
| :--- | :--- | :---: | :--- |
| **SRPF Engine & Audit Ledger** | `ActionExecutor.js`, `StateMachineRunner.js`, `mfo.ledger.js`, `mfo.hold.js`, `mfo.history.js` | **Giữ nguyên** | Không sửa đổi mã nguồn lõi. |
| **Ghi sổ Cửa 2 & Canonical Redirect** | `mfo.gate2.js`, `parentage.mapper.js`, `generation-recompute.worker.js`, `canonical-member-redirect.middleware.js` | **Giữ nguyên & Mở rộng nhẹ** | Giữ nguyên logic `Dual-Write`, `Assertions`, `BFS` tính đời; bổ sung gắn cạnh neo (`AS_CHILD` / `AS_SPOUSE` / `AS_SIBLING`) trước khi ghi các đời con cháu của lô `UNANCHORED`. |
| **Kiểm soát Vòng lặp Đồ thị** | `src/modules/genealogy/topology.guard.js` | **Mở rộng** | Giữ nguyên `acquireTopologyLock` & `assertNoCycle`; **bổ sung hàm mới `assertEarlyNoCycleWithProposedAnchor`** phục vụ kiểm tra vòng lặp sớm ngay tại Cửa 1. |
| **Cửa 1 & Cửa 2 (`MFO_PLAN` / `MFO_RESULT`)** | `mfo.draft.js`, `mfo.service.js`, `mfo.smp.js`, `mfoPlanProcess.definition.js`, `mfoResultProcess.definition.js` | **Mở rộng** | Mở khóa `target_member_id = NULL` (`UNANCHORED` / `CLAN_SETUP`), thêm `isProposalConcretizedComplete` + `Adaptive Auto-Advance` tại BE, và chốt điểm neo tại Cửa 2. |
| **Cấp quyền `UNANCHORED_GRANT` & Worker** | `prisma/schema.prisma`, `src/types/metadata.js`, `src/modules/mfo/mfo.grant.js` *(mới)*, `src/jobs/mfoExpire.worker.js` | **Tạo mới & Mở rộng** | Thêm cột `metadata Json? @default("{}")` vào `user_member_links`, chuẩn hóa namespace `unanchored_grant`, API cấp/thu hồi quyền và cập nhật worker hết hạn. |
| **Entity Resolution** | `entity-resolution.controller.js`, `entity-resolution.service.js`, `EntityResolutionWizard.jsx` | **Mở rộng** | Bắt buộc `gate1Confirmed` & `gate1Note >= 15` ký tự lưu `audit_log`; liên thông với Cửa 2 khi chọn `SAME_PERSON_AS_ANCHOR`. |
| **Giao diện 5L Builder & Admin Review** | `OpMfoPlanPage.jsx`, `OpMfoWorkbenchPage.jsx`, `AdminMfoPlanPage.jsx`, `MfoReviewForm.jsx`, `App.jsx` | **Mở rộng** | Hỗ trợ `Line 0` *"Cần xác định điểm nối"*, `Member Reuse Alert`, tách rõ UI duyệt Cửa 1 vs Cửa 2, và redirect `/op/mfo/small-trees` $\rightarrow$ `/op/mfo/plan`. |
| **Phân hệ `small-trees` cũ** | `src/modules/small-trees/*`, `src/features/mfo/small-trees/*`, bảng `small_trees` | **Deprecate & Migrate 1 lần** | Chạy kiểm kê & migrate 1 lần sang `proposals` trên staging trước khi lên production; chuyển bảng `small_trees` thành Read-Only Archive. |

---

## 2. Thiết kế Chi tiết 5 Điểm Chốt Kỹ thuật (Technical Resolution of Audit Findings)

### 2.1 Quy trình Kiểm kê Dữ liệu & Migrate An toàn `small_trees` (Staging-First & Backup)
Do tại thời điểm lập kế hoạch chưa có số liệu đếm thực tế (`volume`) của bảng `small_trees` trên môi trường staging/production, việc chuyển đổi dữ liệu bắt buộc tuân thủ quy trình **4 bước kiểm soát rủi ro**:
1. **Bước 1 — Khảo sát Volume Dữ liệu Thực tế (Read-Only Audit Query):**
   Chạy truy vấn thống kê trước khi thực thi bất kỳ thao tác ghi nào:
   ```sql
   SELECT tenant_id, status, (deleted_at IS NOT NULL) AS is_deleted, COUNT(*) AS total_rows
   FROM small_trees
   GROUP BY tenant_id, status, (deleted_at IS NOT NULL)
   ORDER BY tenant_id, status;
   ```
   *Phân loại xử lý theo kết quả volume:*
   * Nếu `NHAP = 0` và `CHO_GHEP = 0` (chỉ có dữ liệu test hoặc đã `DA_GHEP`/`HUY`): Bỏ qua bước chuyển đổi bản ghi, chỉ bật cờ Read-Only Archive cho bảng `small_trees`.
   * Nếu có bản ghi `NHAP` hoặc `CHO_GHEP` đang dở dang: Tiến hành Bước 2 & Bước 3.
2. **Bước 2 — Sao lưu Toàn vẹn (Pre-Migration Snapshot Backup):**
   Xuất bản sao lưu riêng bảng `small_trees` và `proposals` trước khi chạy script:
   ```bash
   pg_dump "$DATABASE_URL" --table=small_trees --table=proposals --format=custom \
     --file="backup_mfo_before_u5l_migrate_$(date +%Y%m%d_%H%M%S).dump"
   ```
3. **Bước 3 — Diễn tập trên Staging (`--dry-run` $\rightarrow$ `--execute`):**
   Script `scripts/migrate-small-trees-to-proposals.js` hỗ trợ 2 chế độ:
   * `--dry-run`: In báo cáo chi tiết từng bản ghi sẽ được map (`NHAP -> DRAFT`, `CHO_GHEP -> PENDING/UNDER_REVIEW`, `DA_GHEP/HUY -> ARCHIVE_SKIP`) và kiểm tra tính hợp lệ của `root_member_id`, `owner_user_id` mà không ghi DB.
   * `--execute`: Chạy trong 1 Transaction ACID, gắn dấu vết `payload.migrated_from_small_tree_id = small_trees.id` để đảm bảo **idempotent** (chạy lại nhiều lần không sinh bản ghi trùng).
4. **Bước 4 — Khóa Ghi Cũ (`Deprecate`):**
   Chuyển các endpoint ghi (`POST /api/small-trees`, `PATCH /api/small-trees/:id/status`, `POST /api/small-trees/:id/merge`) sang trả về mã `410 GONE` kèm thông báo điều hướng sang `/api/mfo/plans`, giữ nguyên `GET /api/small-trees` ở chế độ chỉ đọc lịch sử.

### 2.2 Schema Namespace Chuẩn cho `UNANCHORED_GRANT` (Tránh xung đột Metadata)
Qua khảo sát `prisma/schema.prisma` và `src/types/metadata.js`, bảng `user_member_links` hiện chưa có cột `metadata`, trong khi `src/types/metadata.js` đang quản lý chặt chẽ whitelist key cho `onboarding_cases.metadata` (`ALLOWED_METADATA_KEYS`). Để đảm bảo không xung đột với bất kỳ trường hiện hữu hay mở rộng sau này:
1. **Bổ sung cột `metadata Json? @default("{}")` vào model `user_member_links`** trong `prisma/schema.prisma` (migration không khóa bảng, hoàn toàn tương thích ngược).
2. **Định nghĩa bộ chuẩn namespace trong `src/types/metadata.js` (`ALLOWED_UML_METADATA_KEYS`):**
   Chỉ cho phép các khóa root đã đăng ký trong `user_member_links.metadata`, với khóa dành riêng cho tính năng này là **`unanchored_grant`**:
   ```javascript
   // Namespace chuẩn trong user_member_links.metadata:
   {
     "unanchored_grant": {
       "version": 1,
       "enabled": true,
       "max_open_lots": 2,           // Đọc mặc định từ system_configs['MFO_UNANCHORED_GRANT_DEFAULTS']
       "duration_days": 14,          // Giới hạn 7 <= duration_days <= 30
       "granted_by": "admin-uuid",
       "granted_at": "2026-11-29T10:00:00.000Z",
       "expires_at": "2026-12-13T10:00:00.000Z",
       "revoked_by": null,
       "revoked_at": null,
       "reason": "Khảo cứu nhánh chi Ất thất lạc phả ký"
     }
   }
   ```
3. **Hàm hợp nhất an toàn `mergeUserMemberLinkMetadata(currentMetadata, patch)`:** Tương tự `mergeOnboardingMetadata` trong `src/types/metadata.js`, luôn bảo toàn các khóa namespace khác trong `user_member_links.metadata` và chỉ cập nhật đúng nhánh `unanchored_grant`.

### 2.3 Định nghĩa Tầng Xử lý `Adaptive Auto-Advance` (Backend Single Source of Truth)
Logic tự động chuyển tiếp từ Cửa 1 sang Cửa 2 **bắt buộc đặt ở tầng Backend** (không phụ thuộc vào hàm `ready()` của Frontend) để đảm bảo tính nhất quán dữ liệu kể cả khi gọi qua API trực tiếp hoặc mất kết nối giữa chừng:
1. **Hàm kiểm tra chuẩn hóa Backend — `evaluateConcretizationCompleteness(payload)` (đặt tại `src/modules/mfo/mfo.smp.js`):**
   * Đầu vào: `payload` của bản ghi `proposals` (gồm `lot_mode`, `line0_draft_node`, `canvas_delta.draft_children`, `canvas_delta.draft_spouses`, và `smp_staging_data`).
   * Quy tắc kiểm tra:
     * Nếu `lot_mode === 'UNANCHORED'` hoặc `'CLAN_SETUP'`: Nút đỉnh `line0_draft_node` bắt buộc có đủ `full_name` (non-empty), `gender` (`NAM` | `NU`), và `is_alive` (`boolean`).
     * Mọi phần tử trong `canvas_delta.draft_children` (key = `row.id`) phải tồn tại trong `smp_staging_data` và thỏa mãn: `full_name`, `gender`, `is_alive != null`, và `child_type` hợp lệ.
     * Mọi phần tử trong `canvas_delta.draft_spouses` (key = `row.union_id`) phải tồn tại trong `smp_staging_data` và thỏa mãn: `full_name`, `gender`, `is_alive != null`.
   * Đầu ra: `{ isComplete: boolean, totalNodes: number, concretizedCount: number, missingKeys: string[] }`.
2. **Điểm kích hoạt `Adaptive Auto-Advance` tại Backend (`mfoPlanProcess.definition.js` — `sideEffects[SRPF_ACTIONS.APPROVE]`):**
   * Khi `CLAN_ADMIN` / `ELDER` / `BRANCH_HEAD` bấm duyệt khung Cửa 1 (`POST /api/mfo/plans/:id/approve`):
     * Backend đặt `payload.plan_ok = true`.
     * Backend gọi `evaluateConcretizationCompleteness(nextPayload)`:
       * **Nếu `isComplete === true` (EU đã nhập đủ 100% thông tin thành viên ngay từ đầu):** Backend tự động đặt `payload.result_submitted = true`, `payload.adaptive_auto_advanced = true`, `payload.result_submitted_at = now` và chuyển thẳng `proposals.status` sang **`UNDER_REVIEW`** (trạng thái chờ duyệt của Cửa 2 `MFO_RESULT`), đồng thời ghi nhận sự kiện này vào `submission_history` và `audit_logs`.
       * **Nếu `isComplete === false` (EU mới vẽ khung quan hệ):** Giữ `proposals.status = 'APPROVED'` (của Cửa 1) để EU mở giao diện cụ thể hóa điền nốt các nút còn trống rồi mới bấm trình Cửa 2 (`POST /api/mfo/plans/:id/result`).
3. **Đồng bộ Frontend (`OpMfoPlanPage.jsx` & `OpMfoWorkbenchPage.jsx`):**
   * Frontend sử dụng lại kết quả `concretization_summary` trả về từ API (hoặc hàm helper đồng bộ) để hiển thị thanh tiến độ *"Đã điền đủ X/Y nút"* và nhãn nút trình tương ứng; tuyệt đối không tự quyết định trạng thái chuyển cửa ở FE.

### 2.4 Mở rộng `Early DFS Cycle Check` trong `src/modules/genealogy/topology.guard.js`
Khác với `assertNoCycle` hiện tại (chỉ chạy ở Cửa 2 sau khi đã tạo đủ bản ghi con và có `parentId` + `childId` cụ thể), tại bước duyệt Cửa 1 (`POST /api/mfo/plans/:id/approve`) cho lô `UNANCHORED`, các nút con trong lô chưa ghi vào bảng `members`, nhưng Trưởng chi / Elder đã có thể đề xuất **`proposedAnchorMemberId`** trên Cây Chính.
* **Hàm mở rộng mới cần bổ sung vào `src/modules/genealogy/topology.guard.js`:**
  ```javascript
  /**
   * Kiểm tra vòng lặp sớm ngay tại Cửa 1 khi đề xuất điểm neo (proposedAnchorMemberId)
   * cho lô UNANCHORED hoặc kiểm tra điểm gốc (originMemberId) cho lô ANCHORED.
   *
   * @param {object} tx - Prisma Transaction / Client
   * @param {{
   *   tenantId: string,
   *   anchorMemberId: string,
   *   reusedExistingMemberIds?: string[],
   * }} params
   */
  async function assertEarlyNoCycleWithProposedAnchor(tx, {
    tenantId,
    anchorMemberId,
    reusedExistingMemberIds = [],
  })
  ```
* **Cơ chế hoạt động:**
  1. Kiểm tra `anchorMemberId` tồn tại trong `tenantId`, chưa bị xóa mềm (`deleted_at = null`) và chưa bị gộp (`merged_into_id = null`; nếu đã gộp thì tự động phân giải sang `Canonical ID`).
  2. Nếu trong lô 5L có sử dụng lại thành viên đã có trên Sổ Họ (`reusedExistingMemberIds` ở các đời dưới `Line 1..4`), kiểm tra đệ quy bằng `wouldCreateCycleInDb(tx, tenantId, anchorMemberId, reusedId)` cho từng `reusedId`: nếu `anchorMemberId` lại chính là hậu duệ của bất kỳ `reusedId` nào trên Cây Chính, lập tức chặn với mã lỗi **`409 CYCLE_DETECTED_EARLY`** ngay tại Cửa 1 trước khi cho phép chuyển sang Cửa 2.

### 2.5 Bộ Kịch bản Kiểm thử Hết hạn Grant (`DRAFT` vs `SUBMITTED_*`)
Mở rộng `src/jobs/mfoExpire.worker.js` và bộ test tự động `src/tests/mfo-er/wp08-unified-5l-v3.test.js` để bao phủ đầy đủ 2 nhánh trạng thái khi `UNANCHORED_GRANT` quá `expires_at`:
* **Kịch bản A — Lô đang ở trạng thái nháp (`status = 'DRAFT'` hoặc `'NEEDS_REVISION'` chưa trình lại) khi Grant hết hạn:**
  * `mfoExpire.worker.js` quét các `user_member_links` có `metadata.unanchored_grant.expires_at <= now`, tìm các `proposals` tương ứng của user đó có `payload.lot_mode === 'UNANCHORED'` và `status IN ('DRAFT', 'NEEDS_REVISION')`:
  * Tự động cập nhật `status = 'WITHDRAWN'` (tương đương `CANCELLED` trên UI), xóa `hold_member_ids = []`, và ghi `payload.cancel_reason = 'GRANT_EXPIRED'`, `payload.expired_at = now.toISOString()`.
* **Kịch bản B — Lô đã trình duyệt (`status IN ('PENDING', 'UNDER_REVIEW', 'APPROVED')` với `plan_ok = true` và `result_ok != true`) khi Grant hết hạn:**
  * Worker **tuyệt đối không hủy** các lô đã nộp này; giữ nguyên trạng thái để Trưởng chi / Elder (Cửa 1) và `CLAN_ADMIN` (Cửa 2) hoàn tất thẩm định phần dữ liệu đã trình.
  * Đồng thời, khi EU gọi `POST /api/mfo/plans/draft` hoặc `POST /api/mfo/plans` với `lot_mode = 'UNANCHORED'` sau thời điểm `expires_at`, API chặn ngay với mã **`403 UNANCHORED_GRANT_EXPIRED`**.

---

## 3. Sơ đồ Lộ trình & Phụ thuộc Giữa Các Gói Việc (Execution Dependency Graph)

```mermaid
flowchart LR
    classDef w1 fill:#fef3c7,stroke:#d97706,color:#92400e
    classDef w2 fill:#dbeafe,stroke:#2563eb,color:#1e3a8a
    classDef w3 fill:#ecfdf5,stroke:#059669,color:#065f46
    classDef w4 fill:#f3e8ff,stroke:#7e22ce,color:#581c87

    WP1[Lát 1: WP-U5L-01<br/>Khảo sát Volume, Backup,<br/>Migrate small_trees & Grant Schema]:::w1
    WP2[Lát 2: WP-U5L-02<br/>BE Single 5L Pipeline,<br/>Early Cycle Check & Auto-Advance]:::w2
    WP3[Lát 3: WP-U5L-03<br/>FE Adaptive 5L Builder,<br/>Reuse Alert & Redirect]:::w3
    WP4[Lát 4: WP-U5L-04<br/>QA Gates QA-V3-01..09<br/>& Staging Sign-off]:::w4

    WP1 --> WP2
    WP2 --> WP3
    WP3 --> WP4
```

---

## 4. Kế hoạch Triển khai Chi tiết Theo 4 Lát cắt (Work Packages)

### 4.1 Lát 1 (`WP-U5L-01`): Khảo sát Volume, Backup, Migrate `small_trees` & Nền tảng `UNANCHORED_GRANT`
* **Mục tiêu:** Chuẩn bị hạ tầng dữ liệu an toàn trên Staging trước, khóa namespace metadata và thiết lập cơ chế cấp/thu hồi `UNANCHORED_GRANT`.
* **Danh sách đầu việc (Tasks):**
  1. **`WP01-T01` (Audit Volume & Backup trên Staging):** Chạy câu lệnh SQL thống kê số lượng bản ghi `small_trees` theo `status` (`NHAP`, `CHO_GHEP`, `DA_GHEP`, `HUY`) và thực hiện `pg_dump` sao lưu trước khi migrate.
  2. **`WP01-T02` (Migration `schema.prisma` & `metadata.js`):**
     * Thêm `metadata Json? @default("{}")` vào model `user_member_links` trong `prisma/schema.prisma`.
     * Bổ sung `ALLOWED_UML_METADATA_KEYS` (`['unanchored_grant']`) và `mergeUserMemberLinkMetadata` trong `src/types/metadata.js`.
     * Khởi tạo cấu hình mặc định `MFO_UNANCHORED_GRANT_DEFAULTS` (`defaultMaxOpenLots = 2`, `minDurationDays = 7`, `maxDurationDays = 30`, `defaultDurationDays = 14`) trong `system_configs`.
  3. **`WP01-T03` (API Cấp/Thu hồi Grant & Worker Hết hạn):**
     * Tạo `src/modules/mfo/mfo.grant.js` và gắn route `POST /api/mfo/grants/unanchored` (chỉ `CLAN_ADMIN` / `SYSTEM_ADMIN`) trong `mfo.routes.js`.
     * Nâng cấp `src/jobs/mfoExpire.worker.js` xử lý tự động hủy lô `DRAFT` (`GRANT_EXPIRED`) khi `unanchored_grant.expires_at <= now`, giữ nguyên lô đã `SUBMITTED_*`.
  4. **`WP01-T04` (Script Migrate Một lần & Deprecate `small_trees`):**
     * Tạo `scripts/migrate-small-trees-to-proposals.js` hỗ trợ `--dry-run` và `--execute`, chạy thử nghiệm và xác nhận trên Staging.
     * Cập nhật `src/modules/small-trees/small-trees.controller.js` trả `410 GONE` cho các thao tác tạo/sửa/ghép mới.

### 4.2 Lát 2 (`WP-U5L-02`): Nâng cấp Single 5L Pipeline, `Early DFS Cycle Check`, `Adaptive Auto-Advance` & `Entity Resolution` (Backend)
* **Mục tiêu:** Hoàn thiện toàn bộ logic nghiệp vụ 2 cửa hợp nhất ở tầng Backend theo `AMEND-MFO-2026-01 V3.2`.
* **Danh sách đầu việc (Tasks):**
  1. **`WP02-T01` (Early DFS Cycle Check):** Bổ sung `assertEarlyNoCycleWithProposedAnchor` vào `src/modules/genealogy/topology.guard.js`.
  2. **`WP02-T02` (Mở khóa `origin_member_id = NULL` & Quota Guard):** Cập nhật `mfo.draft.js`, `mfo.payload.js` và `mfo.service.js` cho phép `lot_mode = 'UNANCHORED'` (khi có `UNANCHORED_GRANT` còn hạn và số lô mở `< max_open_lots`) hoặc `'CLAN_SETUP'`; chặn `400 UNANCHORED_CHAINING_FORBIDDEN` nếu cố nối vào lô chưa `APPROVED`.
  3. **`WP02-T03` (Cửa 1 & Adaptive Auto-Advance):** Cập nhật `mfo.smp.js` (thêm `evaluateConcretizationCompleteness`) và `mfoPlanProcess.definition.js`:
     * Nhận `proposedAnchorMemberId` tại Cửa 1 và chạy `assertEarlyNoCycleWithProposedAnchor`.
     * Tự động chuyển phiếu sang `UNDER_REVIEW` của Cửa 2 (`result_submitted = true`) nếu `isComplete === true`.
  4. **`WP02-T04` (Cửa 2 Chốt điểm neo & Ghi sổ):** Cập nhật `mfoResultProcess.definition.js` và `mfo.gate2.js`:
     * Chặn `422 INCOMPLETE_SKELETON_NODES` nếu `isComplete === false`.
     * Với lô `UNANCHORED`, bắt buộc có `resolvedAnchorMemberId` và `anchorRelationType` (`AS_CHILD_OF_ANCHOR`, `AS_SPOUSE_OF_ANCHOR`, `AS_SIBLING_OF_ANCHOR`, `SAME_PERSON_AS_ANCHOR`); bắt buộc `anchorOverrideNote >= 15` ký tự nếu khác `proposedAnchorMemberId`.
  5. **`WP02-T05` (Cửa 1 Audit Proof trên Entity Resolution):** Cập nhật `entity-resolution.controller.js` bắt buộc `gate1Confirmed === true` và `gate1Note.trim().length >= 15` lưu `audit_log`.

### 4.3 Lát 3 (`WP-U5L-03`): Hợp nhất Giao diện Adaptive 5L Builder, `Member Reuse Alert` & Điều hướng (Frontend)
* **Mục tiêu:** Đồng bộ giao diện người khai và quản trị theo `PLAN-MFO-2026-SCREEN-DESIGN V2.3`, giữ nguyên Mobile-First, Collapsible Card & No Toast Policy.
* **Danh sách đầu việc (Tasks):**
  1. **`WP03-T01` (Adaptive 5L Builder & `Line 0` Selector):** Cập nhật `OpMfoPlanPage.jsx` và `OpMfoWorkbenchPage.jsx`:
     * Tại `Line 0`, cho phép chọn thành viên Sổ Họ (`ANCHORED`) hoặc *"Cần xác định điểm nối"* (`UNANCHORED` — hiển thị khi API trả về `canCreateUnanchored = true`).
     * Tích hợp **Cảnh báo Tái sử dụng Thành viên (`Member Reuse Alert`)** khi nhập tên thành viên ở bước cụ thể hóa, gắn cờ `is_reused_existing_member = true` khi EU tái sử dụng `EM` Sổ Họ.
     * Hiển thị thanh tiến độ *"Đã điền đủ X/Y nút"* và nhãn nút trình Adaptive.
  2. **`WP03-T02` (Giao diện Duyệt Cửa 1 vs Cửa 2):** Cập nhật `AdminMfoPlanPage.jsx` và `MfoReviewForm.jsx`:
     * Cửa 1: Thu gọn mặc định phần chi tiết cá nhân, tập trung vào khung quan hệ 5 đời + ô đề xuất điểm neo `proposedAnchorMemberId`.
     * Cửa 2: Hiển thị nổi bật danh sách cảnh báo tái sử dụng `EM` Sổ Họ, khối chọn `resolvedAnchorMemberId` + 4 kiểu quan hệ gắn neo và ô `anchorOverrideNote` ($\ge 15$ ký tự khi chọn khác đề xuất Cửa 1).
  3. **`WP03-T03` (Cấp quyền `UNANCHORED_GRANT` & Redirect Route cũ):**
     * Gắn thẻ cấp/thu hồi `UNANCHORED_GRANT` trong giao diện quản lý thành viên của Admin.
     * Cập nhật `src/App.jsx`, `OpHubPage.jsx`, `TreePage.jsx`, `AdminWorkSelectorPage.jsx` trỏ trực tiếp về `/op/mfo/plan` (và giữ `/op/mfo/small-trees` làm redirect tương thích).

### 4.4 Lát 4 (`WP-U5L-04`): Kiểm thử Tự động, Diễn tập Staging & Nghiệm thu (`QA-V3-01` $\rightarrow$ `QA-V3-09`)

| Mã QA | Kịch bản kiểm thử | Kết quả kỳ vọng (Pass Criteria) |
| :--- | :--- | :--- |
| **QA-V3-01** | **Adaptive Auto-Advance:** EU điền đủ 100% khung + chi tiết từ đầu và trình; Cửa 1 duyệt khung. | Backend tự động chuyển `status` sang `UNDER_REVIEW` (Cửa 2) với `result_submitted = true` mà EU không cần thao tác lại. |
| **QA-V3-02** | **Chốt chặn Cửa 2 (`INV-05`):** EU chỉ vẽ khung ở Cửa 1 và cố gọi `submitResult` hoặc Admin gọi `approveResult` khi còn 1 nút trống. | API chặn ngay với HTTP `422 INCOMPLETE_SKELETON_NODES` kèm danh sách `missingKeys`. |
| **QA-V3-03** | **Cấm gối đầu trước khi gắn neo (`INV-01`):** Cố tạo lô 5L nối vào nút của một lô `UNANCHORED` chưa `APPROVED`. | API chặn với HTTP `400 UNANCHORED_CHAINING_FORBIDDEN`. |
| **QA-V3-04** | **Kiểm soát Quota động (`INV-02`):** `EEU` có `max_open_lots = 2` tạo lô `UNANCHORED` thứ 3 khi 2 lô trước đang mở. | API chặn với HTTP `409 UNANCHORED_QUOTA_EXCEEDED`. |
| **QA-V3-05** | **Hết hạn Grant khi lô đang `DRAFT`:** `expires_at <= now` và lô đang ở `DRAFT` / `NEEDS_REVISION`. | `mfoExpire.worker.js` tự động chuyển lô thành `WITHDRAWN` (`cancel_reason = 'GRANT_EXPIRED'`), nhả hold và chặn tạo mới (`403 UNANCHORED_GRANT_EXPIRED`). |
| **QA-V3-06** | **Hết hạn Grant khi lô đã `SUBMITTED_*`:** `expires_at <= now` nhưng lô đã nộp (`PENDING` / `UNDER_REVIEW`). | Worker **giữ nguyên** lô trên hàng đợi duyệt của Cửa 1 / Cửa 2, không tự động hủy. |
| **QA-V3-07** | **Early DFS Cycle Check tại Cửa 1:** Cửa 1 đề xuất `proposedAnchorMemberId` là hậu duệ của một `EM` được tái sử dụng trong lô. | `assertEarlyNoCycleWithProposedAnchor` chặn ngay ở Cửa 1 với HTTP `409 CYCLE_DETECTED_EARLY`. |
| **QA-V3-08** | **Giải trình đổi điểm neo tại Cửa 2:** Cửa 2 chọn `resolvedAnchorMemberId` khác `proposedAnchorMemberId` mà không nhập giải trình $\ge 15$ ký tự. | API chặn với HTTP `400 ANCHOR_OVERRIDE_REASON_REQUIRED`. |
| **QA-V3-09** | **Migrate `small_trees` trên Staging:** Chạy `--dry-run` và `--execute` sau khi backup. | 100% bản ghi `NHAP` / `CHO_GHEP` chuyển sang `proposals` khớp trạng thái; chạy lại lần 2 không sinh bản ghi trùng (idempotent). |

---

## 5. Kế hoạch Kiểm soát Rủi ro & Rollback (Risk Management & Rollback Plan)

| Rủi ro tiềm ẩn | Mức độ | Biện pháp Phòng ngừa | Phương án Rollback (Khôi phục) |
| :--- | :---: | :--- | :--- |
| **Dữ liệu `small_trees` cũ có trường thiếu hoặc trỏ vào member đã xóa** | Trung bình | Chạy `--dry-run` trên Staging để lọc và báo cáo các bản ghi mồ côi trước khi chạy `--execute`. | Khôi phục từ tệp `backup_mfo_before_u5l_migrate_*.dump` và xóa các dòng `proposals` có `payload->>'migrated_from_small_tree_id' IS NOT NULL`. |
| **Ghi đè khóa lạ trong `user_member_links.metadata`** | Thấp | Bắt buộc dùng hàm `mergeUserMemberLinkMetadata` chỉ ghi vào namespace `unanchored_grant`. | Chạy query gỡ khóa `metadata - 'unanchored_grant'` trên bảng `user_member_links`. |
| **Gắn sai điểm neo ở Cửa 2 cho lô `UNANCHORED`** | Trung bình | Bắt buộc qua 2 cửa + Early Cycle Check + giải trình $\ge 15$ ký tự + khóa `pg_advisory_xact_lock`. | Thực hiện quy trình Rollback chuẩn của `AMEND-MFO-2026-02` Mục `MFO-ER-50` dựa trên `audit_logs` và `source_id` (`USER_CONTRIBUTION`). |

---

## 6. Checklist Nghiệm thu Bàn giao Theo Quy chuẩn QX (Q1–Q4)

* **Q1 (Tiên quyết):** Mọi lát cắt đều đối chiếu trực tiếp từ mã nguồn thực tế (`ssot-survey-BE-v3.zip`, `ssot-survey-FE-v3.zip`, `prisma/schema.prisma`), tuyệt đối không phỏng đoán.
* **Q2 (Bảo tồn):** Bảo toàn 100% tên hàm, route cũ, máy trạng thái SRPF, `Dual-Write`, `Assertions` và chú thích lịch sử trong mọi tệp chỉnh sửa.
* **Q3 (Code Format):** Mọi tệp bàn giao đều có đủ header `PATH`, `DATETIME`, `VERSION`, `DESCRIPTION`, `CHANGELOGS` và JSDoc giải thích mục đích từng hàm/khối.
* **Q4 (Bàn giao):** Chỉ đóng gói `.zip` chứa **đúng các tệp được chỉnh sửa hoặc tạo mới** trong từng lát cắt, kèm bản phân tích & giải pháp chi tiết.

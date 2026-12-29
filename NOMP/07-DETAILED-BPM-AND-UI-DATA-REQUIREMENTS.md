# 07 — BPM chi tiết và yêu cầu dữ liệu UI/UX: máy trạng thái, bút phê theo mục, lịch sử và phiên bản hồ sơ

[← 06](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [Chỉ mục](./README.md)

| Thuộc tính | Giá trị |
| :--- | :--- |
| Mã tài liệu | NOMP-07 |
| Ngày lập | 2026-12-29 |
| Phạm vi | Máy trạng thái NOP và MFO (kể cả vòng lặp trình ↔ trả lại ↔ duyệt lại), mô hình dữ liệu lịch sử, yêu cầu UI/UX theo vai trò, Elder Support & Mobile-First, quy tắc Fail-Closed về lịch sử và phản hồi theo mục |
| Đầu vào | Yêu cầu của người dùng khi duyệt bổ sung tài liệu BPM trước Bước 2: mỗi vòng lặp phải hiển thị đủ bút phê các vòng trước; EU phải phản hồi theo từng mục bút phê; UI Admin phải có dữ liệu quá khứ để ra quyết định |
| Trạng thái | Hợp đồng đích (target contract) để Bước 2 đối chiếu code BE & FE. Không sửa, không thay thế tài liệu nguồn. |

> **Quy ước phân biệt hai lớp nội dung (áp dụng xuyên suốt tài liệu):**
> - **(a) Hiện trạng theo tài liệu nguồn** — điều tài liệu nguồn đã quy định, luôn kèm đường dẫn file và mục cụ thể.
> - **(b) Yêu cầu chuẩn NOMP bắt buộc** — hợp đồng đích cho Bước 2, gồm các điểm người dùng yêu cầu mà tài liệu hiện tại chỉ đáp ứng một phần hoặc chưa quy định. Các mục (b) **không** tự đặt mã lỗi, tên cột hay tên trạng thái mới; khi cần một mã lỗi mà nguồn chưa có, tài liệu ghi "mã lỗi chưa được nguồn định nghĩa — Bước 2/người phê chuẩn chốt".
> - Khi các nguồn mâu thuẫn nhau, tài liệu ghi nhận Gap (`G-xx`, xem [06](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md)) và không tự chọn baseline, trừ phần "ngữ nghĩa vòng lặp chuẩn NOMP" ở Mục 1.5 vốn chỉ mô tả hành vi chung của vòng lặp, không chọn bộ tên trạng thái.

---

## 0. Tài liệu nguồn đã đọc cho NOMP-07

| Nhóm | Tài liệu | Nội dung dùng |
| :--- | :--- | :--- |
| NOP | `NOP/NOP-BPA-001_Business_Process_Architecture_v3.1_FINAL_FROZEN.md` | Nhóm trạng thái chưa duyệt / đã kết thúc (INV-NOP-06), DISPUTED |
| NOP | `NOP/NOP-DA-001_Technical_Design_Architecture_v3.1_FINAL_FROZEN.md` | `draft_version`, mã lỗi 423 / 403 / 409, Single Active Case |
| NOP | `NOP/NOP-UXD-001_UI_UX_Standard_and_Wireframes_v3.1_FINAL_FROZEN.md` | Banner 423 `ACCOUNT_NEEDS_REVISION`, 3 kênh phản hồi, cấm Toast tự tắt |
| NOP | `NOP/NOP-IP-001_Implementation_and_Migration_Plan_v3.1_FINAL_FROZEN.md` | Slice 2 "10 chuyển đổi trạng thái", UAT-10, UAT-11 |
| NOP | `NOP/NOP-AMEND-001_v3.1.3_Deferred_Verification_and_Single_SPAF.md` | Lưu nháp DB cho nhánh (a) và CTX-06 |
| NOP | `NOP/NOP-AMEND-002_v3.1.4_Zero_Guest_DB_Search_and_Admin_SideBySide_Verification.md` | 3 quyết định Admin, bút phê tại chỉ mục |
| NOP | `NOP/NOP-AMEND-003 v3.1.6-FINAL.md` | 72h, `SOFT_REJECTED`, `REOPEN`, `revision_history[]`, giải trình 1-1, DELTA-10..14 |
| NOP | `NOP/NOP_Amendment_DEDUP-Final.md` | `NEEDS_REVISION` khi nghi trùng, `CHO_DUYET` |
| MFO | `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` | Máy trạng thái lô 5L (Mục 5), hết hạn grant (Mục 6) |
| MFO | `BFA/MFO/MFO-DOCTRINE-3.0-20261013.docx` | 6 trạng thái + 3 cờ, `MFO_REASON_REQUIRED`, lịch sử "lần trình" |
| MFO | `BFA/MFO/MFO Core Lifecycle 2.0.md` | SRPF `MFO_PLAN` / `MFO_RESULT`, `current_attempt`, BPL `attempt_no` |
| MFO | `BFA/MFO/MFO-CORE-2.0-AMENDMENT1-20261009.md` | Ma trận chuyển trạng thái Gate 1 / Gate 2, `REJECTED` đóng băng |
| MFO | `BFA/MFO/MFO-CORE-2.0-AMENDMENT3-2026-10-10.docx` | Hạn `MFO_TTL_NEEDS_REVISION_HOURS` |
| MFO | `BFA/MFO/Đặc tả Chu trình Trình và Thẩm tra Khung 5L.md` (bản cùng nội dung: `BFA/Reviews/Chu trình Trình và Thẩm tra Khung 5L.md`) | `init_scs`, `review_scs`, `review_rounds`, bút phê từng mục, "Xem lịch sử bút phê Vòng 1" |
| MFO | `BFA/MFO/MFO-phe-duyet-khung-5L-va-to-khai-2026-10-04.docx` | Máy ticket, `reject_reason`, `WITHDRAWN` |
| MFO | `BFA/MFO/MFO-FE-DOCTRINE-2.0-20261012.docx`, `BFA/MFO/MFO-FE-DOCTRINE-2.1-20261012.docx` | `MfoProposalHistoryTimeline.jsx`, dòng thời gian theo vòng |
| MFO | `BFA/MFO/MFO-danh-gia-BE-FE-2026-10-10.docx` | Lệch giữa code và amendment về `review_rounds`, BPL |
| MFO | `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3.md` | `enum provisional_tree_status` |
| MFO | `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-V3.0.md` | `submission_history` khi Adaptive auto-advance |
| Khung | `Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` | State machine chuẩn, Action, Correlation, BPL |
| Khung | `Doctrines docs/Ledgers/EGAL-25 Prisma Usage Doctrine.md` | Mục 6.2: thay đổi nghiệp vụ và BPL cùng transaction |
| Khung | `Doctrines docs/Centralized Error Doctrine/EGAL-CED_Centralized_Error_Doctrine_v1.1.0.docx` | Mã lỗi ổn định, `correlationId` bắt buộc |
| Doctrine | `Doctrines docs/Family Tree Doctrine (FTD)/Standard FTD/TFD-001_Tong-quan-va-nguyen-tac.md` | P-09 truy nguyên và lịch sử thay đổi |

---

## 1. Máy trạng thái đầy đủ của NOP và MFO

### 1.1. Khung chung SRPF (a)

`Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` Mục 5–6 định nghĩa bộ trạng thái generic: `DRAFT`, `SUBMITTED`, `UNDER_REVIEW`, `NEEDS_REVISION` (trung gian) và `APPROVED`, `REJECTED`, `CANCELLED`, `EXPIRED` (kết thúc). Chuyển trạng thái cơ bản:

```text
DRAFT → SUBMITTED (Submit)
SUBMITTED → UNDER_REVIEW (Start Review)
UNDER_REVIEW → NEEDS_REVISION (Return for Revision)
UNDER_REVIEW → APPROVED (Approve)
UNDER_REVIEW → REJECTED (Reject)
NEEDS_REVISION → SUBMITTED (Submit lại)
* → CANCELLED | EXPIRED (tùy điều kiện)
```

Bất biến SRPF số 8: "Nếu process hỗ trợ revision thì phải cho phép quay lại trạng thái có thể Submit lại." Bất biến số 1 và 2: mỗi Action quan trọng (`SUBMIT`, `RETURN_FOR_REVISION`, `APPROVE`, `REJECT`…) sinh một `Correlation_id` mới và mọi Correlation phải được ghi vào Business Ledger (`business_process_logs`).

### 1.2. NOP — hồ sơ gia nhập (`onboarding_cases`)

#### (a) Hiện trạng theo tài liệu nguồn

- **Nhóm chưa duyệt** (INV-NOP-06, `NOP-BPA-001` Mục 0–1; `NOP-DA-001` Mục 0, 2): `DRAFT`, `SUBMITTED`, `UNDER_REVIEW`, `NEEDS_REVISION`, `DISPUTED`.
- **Nhóm đã kết thúc** (`NOP-BPA-001` Mục 0): `APPROVED`, `SOFT_REJECTED`, `PERMANENT_REJECTED`, `CANCELLED`.
- **Tên gọi khác trong nguồn:** `CHO_DUYET` xuất hiện cùng `DRAFT` / `NEEDS_REVISION` cho hồ sơ đang mở (`NOP-IP-001` Slice 1; `NOP-HANDOVER-001` Mục 1; DEDUP v1.5) và là trạng thái đích khi Guest nộp lại (`NOP-AMEND-003` DELTA-14: "từ trạng thái `NEEDS_REVISION` sang `SUBMITTED` / `CHO_DUYET`").
- **"10 chuyển đổi trạng thái"** được `NOP-IP-001` Slice 2 giao cho `nopStateMachine.service.js`, nhưng **không tài liệu NOP nào trong repo liệt kê đủ 10 chuyển đổi** (DA-001 nhắc "State Transition Matrix" ở tiêu đề nhưng không có bảng).
- **Mã phản hồi khi đăng nhập** (`NOP-DA-001` Mục 2): "423 (NEEDS_REVISION / PENDING_APPROVAL không tăng login attempt lock), 403 (PERMANENT_REJECTED), 409 (DRAFT_VERSION_CONFLICT + force_overwrite)". `PENDING_APPROVAL` chỉ xuất hiện ở đây như điều kiện trả 423, không được liệt kê trong nhóm trạng thái của hồ sơ.
- **Thông báo cho người dùng** (`NOP-UXD-001` Mục 1): Banner 423 `ACCOUNT_NEEDS_REVISION` — "Hồ sơ gia nhập của Bác đang cần bổ sung thêm thông tin theo góp ý của Ban Quản trị dòng họ."
- **Vòng lặp bổ sung** (`NOP-AMEND-003` DELTA-10, AC-AMEND-11, AC-AMEND-12): mỗi lần Admin trả `NEEDS_REVISION` đặt `revision_deadline_at = now() + 72h`; quá hạn thì lazy check khi mở trang hoặc gọi API nộp lại chuyển hồ sơ sang `SOFT_REJECTED`; Guest liên hệ Admin để được `REOPEN`. `NOP-IP-001` UAT-10 còn ghi "Vòng N<=3 / 7 ngày" — AMEND-003 Mục 1.1 đã thay bằng 72h.
- **Quyết định của Admin** (`NOP-AMEND-002` DELTA-09): `CONFIRMED_ANCHOR`, `NEEDS_REVISION` (ghi bút phê tại chỉ mục), `DOWNGRADE_TO_ANC0`. DEDUP v1.5: khi nghi trùng, Admin chọn `NEED_EXPLAIN` (`NEEDS_REVISION`).
- **DISPUTED** (INV-NOP-06): khi ≥ 2 hồ sơ cùng Claim/Neo một nút, hồ sơ vào `DISPUTED`; Clan Admin / System Admin chọn 1 hồ sơ thắng, bên còn lại tự động `SOFT_REJECT`.
- **Trạng thái `EXPIRED`:** không xuất hiện như trạng thái hồ sơ NOP trong các tài liệu NOP đã đọc (chỉ có `UNMERGE_WINDOW_EXPIRED` của DEDUP).

```mermaid
stateDiagram-v2
    [*] --> DRAFT: Bắt đầu khai FTBD (nhánh a / CTX-06 lưu nháp DB)
    DRAFT --> SUBMITTED: Guest/EU nộp hồ sơ (PR3 → PR4)
    SUBMITTED --> UNDER_REVIEW: Admin mở thẩm định
    SUBMITTED --> DISPUTED: ≥ 2 hồ sơ cùng Claim/Neo một nút
    UNDER_REVIEW --> DISPUTED: ≥ 2 hồ sơ cùng Claim/Neo một nút
    DISPUTED --> APPROVED: Admin chọn hồ sơ thắng
    DISPUTED --> SOFT_REJECTED: Hồ sơ thua (tự động SOFT_REJECT)
    UNDER_REVIEW --> APPROVED: APPROVE / CONFIRMED_ANCHOR / DOWNGRADE_TO_ANC0
    UNDER_REVIEW --> NEEDS_REVISION: NEEDS_REVISION (bút phê theo chỉ mục), đặt revision_deadline_at = now + 72h
    NEEDS_REVISION --> SUBMITTED: Guest giải trình 1-1 và Lưu & Nộp hồ sơ (SUBMITTED / CHO_DUYET)
    NEEDS_REVISION --> SOFT_REJECTED: Quá revision_deadline_at (lazy check 72h)
    SOFT_REJECTED --> NEEDS_REVISION: Admin REOPEN (trạng thái đích không được nguồn nêu rõ)
    UNDER_REVIEW --> PERMANENT_REJECTED: Từ chối vĩnh viễn
    DRAFT --> CANCELLED: Hủy
    APPROVED --> [*]
    PERMANENT_REJECTED --> [*]
    CANCELLED --> [*]
```

> Sơ đồ trên ghép các trạng thái và chuyển đổi **được nguồn nêu tên**. Các cạnh không được nguồn mô tả tường minh (ví dụ `SUBMITTED → UNDER_REVIEW`, `DRAFT → CANCELLED`, nguồn của `PERMANENT_REJECTED`, trạng thái đích của `REOPEN`) là suy ra từ tên hành động SRPF và cần Bước 2 xác nhận trong `nopStateMachine.service.js`.

| Từ | Hành động | Đến | Điều kiện / dữ liệu ghi | Nguồn |
| :--- | :--- | :--- | :--- | :--- |
| (mới) | Tạo nháp | `DRAFT` | Single Active Case: đã có hồ sơ chưa duyệt → 429 `ACTIVE_CASE_LIMIT_EXCEEDED` | DA-001 Mục 2 |
| `DRAFT` | Lưu nháp | `DRAFT` | Optimistic lock theo `draft_version`; lệch → 409 `DRAFT_VERSION_CONFLICT` + `force_overwrite` | DA-001 Mục 1–2; IP UAT-11 |
| `DRAFT` | Nộp | `SUBMITTED` (hoặc `DISPUTED`) | PR4 khóa hồ sơ, báo Ban Quản trị | BPA-001 Mục 2 |
| Chờ duyệt | `NEEDS_REVISION` | `NEEDS_REVISION` | Bút phê tại chỉ mục; `revision_deadline_at = now() + 72h`; tạo `round` mới trong `revision_history[]`; reset `guest_section_replies` | AMEND-002 DELTA-09; AMEND-003 DELTA-10, DELTA-11, AC-AMEND-11 |
| `NEEDS_REVISION` | Lưu & Nộp hồ sơ | `SUBMITTED` / `CHO_DUYET` | Cập nhật mới 100% `registration_profile`; ghi `guest_section_replies` + `guest_submitted_at` vào `round` đang mở; báo `CLAN_ADMIN` | AMEND-003 DELTA-10, DELTA-14, AC-AMEND-15 |
| `NEEDS_REVISION` | Quá 72h | `SOFT_REJECTED` | Lazy check khi mở trang / gọi API nộp lại | AMEND-003 DELTA-10, AC-AMEND-12 |
| `SOFT_REJECTED` | `REOPEN` | mở lại (nguồn không nêu rõ trạng thái đích) | Admin thực hiện | AMEND-003 DELTA-10; IP UAT-10 |
| Chờ duyệt | `APPROVE` | `APPROVED` | Transaction APPROVE → `MFO_BOOTSTRAP_SEED` → cửa hứng | DA-001 Mục 2 |
| `DISPUTED` | Chọn hồ sơ thắng | `APPROVED` / `SOFT_REJECTED` | Bên thua tự động `SOFT_REJECT` | BPA-001 INV-NOP-06 |

#### (b) Yêu cầu chuẩn NOMP bắt buộc

1. Bước 2 phải lập bảng đủ "10 chuyển đổi trạng thái" từ code `nopStateMachine.service.js` và đối chiếu với bảng trên; mọi chuyển đổi không có trong nguồn phải được ghi nhận.
2. Phải xác định `CHO_DUYET` và `PENDING_APPROVAL` là trạng thái lưu trong DB hay chỉ là nhãn / điều kiện phản hồi; nếu là alias thì phải có ánh xạ tường minh.
3. Vòng lặp `NEEDS_REVISION ↔ SUBMITTED` của NOP phải giữ nguyên `revision_history[]` qua mọi vòng (xem Mục 2).

### 1.3. MFO — Cửa 1 (khung ý đồ 5L) và Cửa 2 (tờ khai & ghi sổ)

#### (a) Hiện trạng theo tài liệu nguồn — ba bộ trạng thái khác nhau (G-12)

**Bộ 1 — BPMN 1.7 Mục 5** (`PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md`):

```mermaid
stateDiagram-v2
    [*] --> DRAFT: Khởi tạo lô 5L
    DRAFT --> SUBMITTED_PLAN: Trình duyệt Cửa 1
    SUBMITTED_PLAN --> NEEDS_REVISION_PLAN: Cửa 1 trả về chỉnh sửa khung
    NEEDS_REVISION_PLAN --> SUBMITTED_PLAN: EU sửa khung và trình lại
    SUBMITTED_PLAN --> CANCELLED: Rút yêu cầu (USER_WITHDRAWN) / Cửa 1 từ chối / Grant hết hạn
    SUBMITTED_PLAN --> PLAN_APPROVED: Cửa 1 duyệt khung, chưa đủ chi tiết
    SUBMITTED_PLAN --> SUBMITTED_RESULT: Cửa 1 duyệt khung và đã đủ 100% chi tiết (Adaptive)
    PLAN_APPROVED --> SUBMITTED_RESULT: EU điền đủ 100% nút chi tiết và trình Cửa 2
    SUBMITTED_RESULT --> NEEDS_REVISION_RESULT: Cửa 2 trả về bổ sung hồ sơ
    NEEDS_REVISION_RESULT --> SUBMITTED_RESULT: EU sửa và trình lại
    SUBMITTED_RESULT --> APPROVED: Cửa 2 chốt điểm neo (nếu UNANCHORED) và ghi Cây Chính
    SUBMITTED_RESULT --> REJECTED: Cửa 2 từ chối
    APPROVED --> [*]
    CANCELLED --> [*]
    REJECTED --> [*]
```

BPMN 1.7 Mục 6: grant `UNANCHORED_GRANT` hết hạn khi lô còn `DRAFT` → `CANCELLED` với lý do `GRANT_EXPIRED`; nếu lô đã trình (`SUBMITTED_PLAN`, `PLAN_APPROVED`, `SUBMITTED_RESULT`) thì không tự hủy.

**Bộ 2 — MFO-DOCTRINE-3.0** (13/10/2026, Mục 3): "Chỉ có sáu trạng thái: DRAFT, PENDING, UNDER_REVIEW, NEEDS_REVISION, APPROVED, REJECTED. Không thêm trạng thái mới." Cửa được phân biệt bằng ba cờ `plan_ok`, `result_submitted`, `result_ok`. `NEEDS_REVISION` + `plan_ok = false` = "Nhánh phả hệ cần sửa"; `NEEDS_REVISION` + `plan_ok = true` = "Tờ khai cần sửa". `REJECTED` là đóng: "Không sửa, không xóa, không trình lại."

**Bộ 3 — Core Lifecycle 2.0 + Amendment 1** (máy ticket, dùng SRPF `MFO_PLAN` và `MFO_RESULT`):

| Cửa | Từ | Hành động | Đến | Dữ liệu ghi | Nguồn |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | (khởi tạo) / `DRAFT` | `SAVE_DRAFT` | `DRAFT` | `plan_ok = false` | Amendment 1 Mục 1 |
| 1 | `DRAFT` | `SUBMIT` | `PENDING` | Sinh `init_scs`; BPL `MFO_PLAN_SUBMITTED`, `attempt_no: 1` | Amendment 1 Mục 1; Đặc tả Chu trình 5L Bước 1 |
| 1 | `PENDING` | `RETURN_FOR_REVISION` | `NEEDS_REVISION` | Lưu `admin_note`; lưu vòng vào `review_rounds`; BPL `MFO_PLAN_RETURNED` | Amendment 1 Mục 1; Đặc tả Chu trình 5L Mục 3, Bước 3 |
| 1 | `NEEDS_REVISION` | `SUBMIT` | `PENDING` | Tăng `current_attempt`; sinh `init_scs` mới | Amendment 1 Mục 1; Đặc tả Chu trình 5L Mục 3 |
| 1 | `PENDING` | `APPROVE` | `APPROVED` (Amendment 1) / `UNDER_REVIEW` (Đặc tả Chu trình 5L, tài liệu phê duyệt 04/10) | `plan_ok = true`, chốt `granted_generation`; BPL `MFO_PLAN_APPROVE` | Amendment 1 Mục 1; Đặc tả Chu trình 5L Bước 5 |
| 1 | `PENDING` / `NEEDS_REVISION` | Bác bỏ vĩnh viễn | `REJECTED` | Bắt buộc `reject_reason` | Đặc tả Chu trình 5L Mục 3 |
| 1 | `PENDING` / `NEEDS_REVISION` | Rút hồ sơ | `WITHDRAWN` | Founder chủ động hủy khi chưa vào xưởng | Đặc tả Chu trình 5L Mục 3; tài liệu phê duyệt 04/10 (`abortPlan`) |
| 2 | `APPROVED` (Cửa 1) | `SUBMIT` | `UNDER_REVIEW` | `result_submitted = true` | Amendment 1 Mục 2 |
| 2 | `UNDER_REVIEW` | `RETURN_FOR_REVISION` | `NEEDS_REVISION` | `result_submitted = false`, lưu `admin_note` | Amendment 1 Mục 2 |
| 2 | `NEEDS_REVISION` (`plan_ok = true`) | `SUBMIT` | `UNDER_REVIEW` | `result_submitted = true`, trình lại tờ khai | Amendment 1 Mục 2 |
| 2 | `UNDER_REVIEW` | `APPROVE` | `APPROVED` | `result_ok = true`, ghi CSDL thật | Amendment 1 Mục 2 |
| 2 | `UNDER_REVIEW` | `REJECT` | `REJECTED` | `result_ok = false`, lưu `admin_note`; đóng băng | Amendment 1 Mục 2–3 |

Ghi chú về tên trạng thái: các tên `RETURNED`, `COMMITTED`, `ABORTED`, `RESULT_SUBMITTED` **không** xuất hiện như trạng thái trong các nguồn đã đọc. Nguồn dùng `MFO_PLAN_RETURNED` (tên hành động BPL), `result_ok = true` / "Đã ghi sổ", `WITHDRAWN` (`abortPlan`), `CANCELLED`, và cờ `result_submitted` / trạng thái `SUBMITTED_RESULT`.

```mermaid
stateDiagram-v2
    state "Cửa 1 — Khung ý đồ (MFO_PLAN)" as G1 {
        [*] --> DRAFT
        DRAFT --> PENDING: SUBMIT (init_scs, attempt 1)
        PENDING --> NEEDS_REVISION_G1: RETURN_FOR_REVISION (bút phê, review_rounds)
        NEEDS_REVISION_G1 --> PENDING: SUBMIT lại (current_attempt + 1)
        PENDING --> PLAN_OK: APPROVE (plan_ok = true, granted_generation)
        PENDING --> REJECTED_G1: REJECT (reject_reason)
        NEEDS_REVISION_G1 --> REJECTED_G1: REJECT (reject_reason)
        PENDING --> WITHDRAWN: Founder rút hồ sơ
    }
    state "Cửa 2 — Tờ khai & ghi sổ (MFO_RESULT)" as G2 {
        PLAN_OK --> UNDER_REVIEW: SUBMIT tờ khai (result_submitted = true)
        UNDER_REVIEW --> NEEDS_REVISION_G2: RETURN_FOR_REVISION (result_submitted = false)
        NEEDS_REVISION_G2 --> UNDER_REVIEW: SUBMIT lại tờ khai
        UNDER_REVIEW --> COMMITTED_BOOK: APPROVE (result_ok = true, ghi sổ)
        UNDER_REVIEW --> REJECTED_G2: REJECT
    }
```

> Nhãn `NEEDS_REVISION_G1`, `NEEDS_REVISION_G2`, `PLAN_OK`, `COMMITTED_BOOK`, `REJECTED_G1`, `REJECTED_G2` trong sơ đồ chỉ để phân biệt hai cửa khi vẽ; trong máy ticket của nguồn, hai cửa dùng chung tên `NEEDS_REVISION` / `REJECTED` và phân biệt bằng cờ `plan_ok`.

#### (b) Yêu cầu chuẩn NOMP bắt buộc

1. **Quyết định Baseline đã chốt (G-12):** Dùng **6 trạng thái** (`DRAFT`, `PENDING`, `UNDER_REVIEW`, `NEEDS_REVISION`, `APPROVED`, `REJECTED`) + **3 cờ** (`plan_ok`, `result_submitted`, `result_ok`) làm chuẩn đối chiếu chính cho MFO; Bước 2 đối chiếu `schema.prisma`, SRPF definitions và API/FE với chuẩn này và lập bảng ánh xạ nếu còn nơi dùng bộ tên khác.
2. Dù dùng bộ tên nào, vòng lặp phải giữ được ngữ nghĩa ở Mục 1.5.

### 1.4. Kho Cụm Dự bị `provisional_trees`

#### (a) Hiện trạng theo tài liệu nguồn

`BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3.md` Mục 4 định nghĩa `enum provisional_tree_status`: `DRAFT` → `SUBMITTED_GATE1` → `VERIFIED_CLUSTER` → `READY_FOR_GATE2` → `MERGED`; `REJECTED` ("Cửa 1 hoặc Cửa 2 từ chối"). API: `POST /api/provisional-trees/:id/verify-gate1`, `POST /api/provisional-trees/:id/attach-anchor`. Nguồn **không** định nghĩa trạng thái trả lại để sửa (`NEEDS_REVISION`) cho `provisional_trees`, cũng không định nghĩa lịch sử bút phê cho cụm dự bị.

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> SUBMITTED_GATE1: Nộp Cửa 1
    SUBMITTED_GATE1 --> VERIFIED_CLUSTER: Cửa 1 xác nhận lưu kho
    VERIFIED_CLUSTER --> READY_FOR_GATE2: attach-anchor (resolved_anchor_member_id != NULL, DAG hợp lệ)
    READY_FOR_GATE2 --> MERGED: Cửa 2 duyệt hợp nhất
    SUBMITTED_GATE1 --> REJECTED: Cửa 1 từ chối
    READY_FOR_GATE2 --> REJECTED: Cửa 2 từ chối
```

#### (b) Yêu cầu chuẩn NOMP bắt buộc

Nếu Bước 2 thấy `provisional_trees` có vòng trả lại để sửa trong code, hoặc nếu ANC-0 đi qua kho này (G-04, G-05), thì các hợp đồng lịch sử / bút phê / phản hồi theo mục ở Mục 2–4 áp dụng tương tự. Nếu không có vòng trả lại, Bước 2 ghi nhận rõ "không áp dụng".

### 1.5. Ngữ nghĩa vòng lặp chuẩn NOMP (b)

Áp dụng cho mọi vòng lặp thẩm định của NOMP (NOP, Cửa 1 MFO, Cửa 2 MFO), độc lập với tên trạng thái:

1. **Trình (vòng k):** lưu snapshot bất biến của nội dung được trình ở vòng k.
2. **Trả lại:** người thẩm định ghi bút phê (tối thiểu theo nguồn: bút phê tại mục bị từ chối hoặc bút phê chung); vòng k được đóng và lưu vào lịch sử.
3. **Sửa & trình lại (vòng k+1):** người trình thấy toàn bộ bút phê của các vòng trước và phản hồi theo từng mục bút phê của vòng vừa bị trả; snapshot vòng k+1 được lưu riêng, không ghi đè vòng k.
4. **Duyệt lại:** người thẩm định thấy lịch sử các vòng, phản hồi từng mục của người trình và khác biệt nội dung trước/sau, rồi mới quyết định.
5. **Kết thúc:** duyệt, từ chối cuối cùng, rút, hoặc hết hạn theo quy định riêng của từng tiến trình (NOP: 72h → `SOFT_REJECTED`, có `REOPEN`).

---

## 2. Mô hình dữ liệu lịch sử

### 2.1. Annotation / Bút phê theo từng mục

#### (a) Hiện trạng theo tài liệu nguồn

| Tiến trình | Cấu trúc bút phê | Khóa mục | Nguồn |
| :--- | :--- | :--- | :--- |
| NOP | `review_note` và `revision_section_notes` dạng phẳng (bị ghi đè qua các vòng trước AMEND-003); `revision_history[].admin_overall_note`, `revision_history[].admin_section_notes` | Chỉ mục Mục (ví dụ `"Mục III"`) | AMEND-003 DELTA-11, Mục 3 |
| NOP | Admin "Ghi bút phê chi tiết vào chỉ mục tương ứng" khi trả `NEEDS_REVISION` | Chỉ mục Mục III | AMEND-002 DELTA-09 |
| MFO Cửa 1 | `init_scs[]`: `item_id`, `depth`, `target_node_id`, `summary_text`, `action_type`; `review_scs[]`: `item_id`, `decision` (`ACCEPT` / `REJECT`), `admin_note`; `global_admin_note` | `item_id` + `target_node_id` | Đặc tả Chu trình 5L Mục 2.1–2.3 |
| MFO | "Bắt buộc có Bút phê tại mục bị từ chối hoặc Bút phê chung" khi trả về | — | Đặc tả Chu trình 5L Mục 3 |
| MFO | `reject_reason` "Bắt buộc khi từ chối hoặc trả"; "Từ chối không có reason thì không nhận" | — | Tài liệu phê duyệt 04/10 Mục 6, 11.1 |
| MFO | `MFO_REASON_REQUIRED` — "Hãy ghi ý kiến trước khi gửi." | — | MFO-DOCTRINE-3.0 Mục 8 |
| MFO Cửa 1 (FE) | "Yêu cầu nhập lý do vào ô Bút phê tổng thể" khi trả sửa khung | — | FE Doctrine 2.0 Mục III.3 |

**Phản hồi của người trình theo từng mục:**

| Tiến trình | Hiện trạng | Nguồn |
| :--- | :--- | :--- |
| NOP | Có: `guest_section_replies` theo mục, `guest_overall_reply`; "Guest bắt buộc giải trình lại cho từng mục có bút phê trong vòng hiện tại"; nút `Lưu & Nộp hồ sơ` bị khóa nếu thiếu giải trình | AMEND-003 DELTA-11, DELTA-12, AC-AMEND-14, AC-AMEND-15 |
| NOP | Ví dụ JSON dùng khóa `"Mục III"` cho `admin_section_notes` nhưng `"MUC_3"` cho `guest_section_replies` — nguồn không nói hai khóa được ghép cặp thế nào | AMEND-003 Mục 3 |
| MFO | Không thấy trường phản hồi theo mục của người trình. Người trình chỉ "Hover hoặc click vào node mở tooltip hiển thị Bút phê", sửa Canvas, rồi trình lại | Đặc tả Chu trình 5L Bước 3–4 |

#### (b) Yêu cầu chuẩn NOMP bắt buộc — bản ghi bút phê theo mục

Mỗi bút phê là một bản ghi logic (có thể lưu trong JSON hiện có như `revision_history[]` hoặc `review_rounds[]`; NOMP không yêu cầu tạo bảng mới — SRPF Mục 1.3 không bắt tạo model mới) gồm:

| Trường logic | Ý nghĩa | Tương ứng trong nguồn |
| :--- | :--- | :--- |
| Tiến trình + hồ sơ | NOP `onboarding_cases` / MFO `proposals` / `provisional_trees` | — |
| Cửa | NOP thẩm định / MFO Cửa 1 / MFO Cửa 2 | `plan_ok` phân biệt cửa trong Doctrine 3.0 |
| Vòng | Số vòng | NOP `round`; MFO `attempt_no` / `current_attempt` |
| Khóa mục | Mục / nút / trường bị bút phê | NOP chỉ mục Mục; MFO `item_id`, `target_node_id` |
| Quyết định | Chấp thuận / từ chối / cần sửa | MFO `decision` `ACCEPT` / `REJECT` |
| Nội dung bút phê | Gắn với mục; nguồn MFO cho phép thay bằng bút phê chung (Đặc tả Chu trình 5L Mục 3) | `admin_note`, `admin_section_notes`, `global_admin_note` |
| Người bút phê, thời điểm | Truy nguyên theo TFD P-09 | `admin_id`, `admin_reviewed_at`; `reviewer_user_id`, `reviewed_at` |
| **Phản hồi của EU theo mục** | EU nêu đã sửa gì hoặc giải trình vì sao giữ nguyên | NOP `guest_section_replies`; MFO chưa có |
| Thời điểm EU phản hồi | — | NOP `guest_submitted_at` |
| Tham chiếu chứng cứ / khác biệt trước–sau | Tùy chọn, phục vụ Admin đối chiếu | Chưa có trong nguồn |

Khóa mục của bút phê và của phản hồi EU phải ghép cặp được 1-1 (xử lý điểm lệch `"Mục III"` / `"MUC_3"` của NOP).

### 2.2. Process Log

#### (a) Hiện trạng theo tài liệu nguồn

- SRPF Mục 8: `business_process_logs` là Business Ledger bắt buộc; Mục 9.3: ghi theo từng Action + Correlation, tuân thủ Snapshot Doctrine.
- `Doctrines docs/Ledgers/EGAL-25 Prisma Usage Doctrine.md` Mục 6.2: "Các thay đổi nghiệp vụ chính thức và Business Process Ledger phải nằm trong cùng transaction."
- MFO: BPL append-only với `process_type`, `action` (`MFO_PLAN_SUBMITTED` | `MFO_PLAN_RETURNED` | `MFO_PLAN_APPROVE` | `MFO_PLAN_REJECT`), `actor`, `ticket_id`, `from_status`, `to_status`, `attempt_no`, `payload_snapshot` (Đặc tả Chu trình 5L Mục 5.1; Core Lifecycle 2.0 Mục VI). `audit_logs` dùng `THEM_MOI` / `CAP_NHAT` / `XOA`.
- `submission_history`: chỉ được nhắc một lần, khi Adaptive auto-advance ghi sự kiện vào `submission_history` và `audit_logs` (`PLAN-MFO-2026-IMPLEMENTATION-V3.0.md`); nguồn không mô tả cấu trúc.
- `MFO-danh-gia-BE-FE-2026-10-10.docx`: "BPL | mfoWriteBpl luôn ghi MFO_PLAN_SUBMIT | Đúng processType của hành động"; "Payload duyệt | Service dựng review_rounds, SRPF không nhận đủ".
- Tài liệu phê duyệt 04/10 Mục 6: "Quy trình không đọc trạng thái từ business_process_logs. Cột status và cờ trong payload mới là máy trạng thái."
- TFD P-09: "Các thay đổi quan trọng PHẢI có người thực hiện, thời điểm, nội dung trước/sau và lý do hoặc tham chiếu đến yêu cầu sửa đổi. Không xóa âm thầm kết luận đã được công bố."

#### (b) Yêu cầu chuẩn NOMP bắt buộc

1. Mỗi hành động trình, trả lại, trình lại, duyệt, từ chối, rút, hết hạn ghi một bản ghi BPL với `correlation_id` riêng (SRPF), `attempt_no`/`round`, `from_status`, `to_status`, tác nhân, và snapshot nội dung.
2. BPL và thay đổi trạng thái nằm trong cùng transaction; ghi BPL thất bại thì rollback (Mục 4).
3. Lịch sử hiển thị cho người dùng đọc từ kho lịch sử vòng (`revision_history[]`, `review_rounds[]`), không suy ra từ BPL.

### 2.3. Version của hồ sơ

#### (a) Hiện trạng theo tài liệu nguồn

| Cơ chế | Nội dung | Nguồn |
| :--- | :--- | :--- |
| `draft_version` (NOP) | Trường của SPAF v2.0-NOP; xung đột → 409 `DRAFT_VERSION_CONFLICT` + `force_overwrite` | DA-001 Mục 1–2 |
| `registration_profile` (NOP) | Mỗi lần "Lưu & Nộp hồ sơ", cập nhật mới 100%; AMEND-003 không nói lưu bản cũ của `registration_profile` theo vòng | AMEND-003 DELTA-10 |
| `revision_history[]` (NOP) | Mỗi vòng lưu `round`, `created_at`, `admin_reviewed_at`, `admin_id`, `admin_overall_note`, `admin_section_notes`, `guest_submitted_at`, `guest_overall_reply`, `guest_section_replies` | AMEND-003 Mục 3 |
| `current_attempt` + `review_rounds[]` (MFO) | Mỗi vòng lưu `attempt_no`, `submitted_at`, `requester_user_id`, `init_scs`, `reviewed_at`, `reviewer_user_id`, `review_scs`, `global_admin_note`, `outcome` | Đặc tả Chu trình 5L Mục 2.3 |
| Khóa lạc quan MFO | Gửi `updated_at`; lệch → 409 `OPTIMISTIC_LOCK_CONFLICT` | FE Doctrine 2.0 Phần V; Doctrine 3.0 Mục 8 |

#### (b) Yêu cầu chuẩn NOMP bắt buộc

1. Mỗi lần trình / trình lại tạo một snapshot bất biến của nội dung hồ sơ tại vòng đó; mỗi lần thẩm định gắn với đúng snapshot đã trình.
2. Không ghi đè hoặc xóa snapshot, bút phê, phản hồi của vòng cũ (TFD P-09; FE Doctrine 2.0 IV.2 "đóng băng 100%").
3. Lệnh trả lại, trình lại, duyệt phải mang số vòng / phiên bản mà người thao tác đang xem; lệch thì từ chối bằng cơ chế xung đột phiên bản đã có (NOP 409 `DRAFT_VERSION_CONFLICT`; MFO 409 `OPTIMISTIC_LOCK_CONFLICT`).

---

## 3. Yêu cầu UI/UX và dữ liệu hiển thị theo vai trò

### 3.1. Ba hợp đồng UX/dữ liệu bắt buộc

#### Hợp đồng 1 — Hiển thị xuyên suốt lịch sử bút phê

- **(a) Nguồn:** NOP — Card `Lịch sử Bút phê & Giải trình` trên `/admin/approval`, timeline, "mặc định chỉ render 5 vòng gần nhất", có nút *Xem thêm* (AMEND-003 DELTA-11, Mục 3, AC-AMEND-16). Nguồn không nói rõ Guest trên `/onboarding/nop` thấy lịch sử các vòng trước hay chỉ khung vàng của vòng hiện tại (DELTA-12). MFO — Admin ở vòng 2 có nút "Xem lịch sử bút phê Vòng 1" (Đặc tả Chu trình 5L Bước 4); cả EU lẫn Admin tra cứu lịch sử qua `MfoProposalHistoryTimeline.jsx`, vòng mới mở, vòng cũ gập (FE Doctrine 2.0 IV.1–IV.2); Doctrine 3.0: "Lịch sử gọi 'lần trình', mặc định thu."
- **(b) NOMP:** Ở mọi vòng k ≥ 2, **cả EU lẫn Admin/CLAN_ADMIN** đều truy cập được **toàn bộ** bút phê của các vòng 1..k−1, theo timeline vòng và gắn trực tiếp vào từng mục/nút. Được phép gập hoặc phân trang (như giới hạn 5 vòng của NOP) nhưng không được xóa, ẩn vĩnh viễn hoặc làm mất đường xem. Nộp lại không được làm mất lịch sử.

#### Hợp đồng 2 — Phản hồi của EU theo từng mục bút phê

- **(a) Nguồn:** NOP đã bắt buộc: "Mọi mục có bút phê từ Ban Quản trị đều bắt buộc Guest nhập phản hồi giải trình ngay trong Card đó mới mở khóa nút `Lưu & Nộp hồ sơ`" (AMEND-003 DELTA-12); vòng mới không kế thừa giải trình vòng trước (DELTA-11). MFO chưa có phản hồi theo mục của người trình (Mục 2.1).
- **(b) NOMP:** Khi hồ sơ bị trả lại, EU **bắt buộc** phản hồi gắn với **từng mục bút phê** đang mở (đã sửa gì, hoặc giải trình vì sao giữ nguyên). Một ô nhận xét chung không thay thế phản hồi theo mục. Áp dụng cho cả NOP và MFO (Cửa 1, Cửa 2).

#### Hợp đồng 3 — UI Admin / CLAN_ADMIN có đủ dữ liệu quá khứ

- **(a) Nguồn:** NOP — Admin luôn đọc `registration_profile` mới nhất, thấy timeline từng cặp "Admin hỏi ↔ Guest đáp" (AMEND-003 Mục 3); AMEND-002 đối chiếu song song hai cột. MFO — Admin xem lịch sử bút phê vòng trước và "Soi lại Snapshot Canvas / Tờ khai Vòng cũ" ở chế độ Read-Only (FE Doctrine 2.0 IV.2).
- **(b) NOMP:** Màn thẩm định hiển thị song song: (i) lịch sử các vòng trình và bút phê trước; (ii) phản hồi từng mục của EU cho từng bút phê vòng trước; (iii) khác biệt giá trị cũ và mới giữa snapshot vòng trước và vòng hiện tại; (iv) trạng thái liên kết / ủy quyền liên quan (`user_member_links`, `profile_edit_grants`, `mfo_flow_id`, `granted_generation`) để Admin biết hồ sơ đang đi theo flow nào. Riêng điểm (iii) và (iv) là yêu cầu đích; nguồn chưa quy định hiển thị khác biệt theo trường hay khối ngữ cảnh liên kết trên màn thẩm định.

### 3.2. Ma trận vai trò × trạng thái

Vai trò: **EU** (Guest / EEU / người trình MFO), **Admin thẩm định** (NOP: Clan Admin tại `/admin/approval`; MFO Cửa 1: Elder / `BRANCH_HEAD`), **CLAN_ADMIN** (MFO Cửa 2; `REOPEN` trong NOP).

| Giai đoạn | EU thấy / làm | Admin thẩm định thấy / làm | CLAN_ADMIN thấy / làm |
| :--- | :--- | :--- | :--- |
| Nháp ban đầu | Sửa toàn bộ; lưu nháp (NOP: `draft_version`; MFO: `updated_at`); trình | Chưa có hồ sơ trong hàng đợi | Chưa có |
| Đã trình / chờ duyệt | Chỉ xem; NOP hiện trạng thái chờ; MFO đóng băng Canvas | Nội dung vòng hiện tại; với vòng ≥ 2: lịch sử + phản hồi từng mục + khác biệt (Hợp đồng 3); quyết định duyệt / trả lại / từ chối | MFO Cửa 2: như Admin thẩm định, thêm điểm neo, `mfo_flow_id`, `granted_generation` |
| Bị trả lại / cần sửa | Khung bút phê vòng hiện tại + **toàn bộ bút phê các vòng trước** (Hợp đồng 1); ô phản hồi **tại từng mục** (Hợp đồng 2); sửa nội dung; NOP hiện hạn 72h | Xem hồ sơ đã trả, chờ EU nộp lại | Như Admin thẩm định |
| Trình lại vòng k | Chỉ xem; xem lại lịch sử mọi vòng | Checklist vòng k + lịch sử vòng 1..k−1 + phản hồi từng mục của EU + khác biệt; kiểm tra mục cũ đã được xử lý chưa | Như Admin thẩm định |
| Đã duyệt / đã ghi sổ | Xem kết quả; lịch sử chỉ đọc | Lịch sử chỉ đọc | MFO: kết quả ghi sổ; lịch sử chỉ đọc |
| Từ chối / rút / hết hạn | Xem lý do / bút phê; MFO `REJECTED` đóng băng, không nộp lại (Amendment 1 Mục 4); NOP `SOFT_REJECTED` hướng dẫn liên hệ Admin để `REOPEN` | Lịch sử chỉ đọc; NOP: `REOPEN` | NOP: `REOPEN` |

Chuẩn Elder-First của NOP-UXD-001 (chữ ≥ 17px, 3 kênh phản hồi, cấm Toast tự tắt) và SRPF Mục 9.5 (Elder Support) áp dụng cho mọi thông báo lỗi ở Mục 4. Đặc tả đầy đủ về Elder Support và Mobile-First: xem **Mục 3.4** bên dưới.

### 3.4. Ràng buộc UX bắt buộc: Elder Support & Mobile-First Doctrine

Phần **(a)** dưới đây (3.4.1–3.4.3) trích nguyên giá trị từ tài liệu nguồn. Mọi đơn vị (px, pt, dp, KB) được giữ như trong nguồn, không quy đổi. Phần **(b)** (3.4.5) là danh mục kiểm tra cho Bước 2. Khi các nguồn quy định khác nhau, NOMP ghi nhận tại **3.4.4** và không tự chọn baseline (xem [G-24](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md)).

**Lưu ý thuật ngữ:** **Elder Support** là hỗ trợ trợ năng cho người dùng (chữ lớn, nút lớn, giọng nói). **Elder / ELDER** trong MFO là vai trò Bô lão thẩm định hoặc được tham vấn ở Cửa 1 (`BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` Mục 0.1). Trợ năng không phụ thuộc vai trò phân quyền: người cao tuổi có thể là trưởng họ, người am hiểu lịch sử hoặc người biên tập (`Doctrines docs/Ledgers/3-Jun-2026 01_EGAL_25.x_Communication_Architecture_EN.md` Mục 2.2, Problem Category E).

| Tên viết tắt | Đường dẫn tài liệu nguồn (từ gốc repo) |
| :--- | :--- |
| ACXD | `Architecture docs/SERIE-B/Serie B - [VOL I - 02] BUSINESS DOCTRINE BLUEPRINT (REVISED V2.1).md` |
| Vision V3 | `Architecture docs/SERIE-B/Serie B - [VOL I - 01] Product Vision Blueprint V3.md` |
| Product Arch | `Architecture docs/SERIE-B/Serie B - [VOL I - 03] PRODUCT ARCHITECTURE BLUEPRINT (REVISED V2.1).md` |
| AI & Elder | `Architecture docs/SERIE-B/[VOL II - 08] AI & ELDER SUPPORT DOMAIN SPECIFICATION (REVISED V3.1).md` |
| Level C | `Architecture docs/SERIE-B/LEVEL C: ARCHITECTURE REALIZATION SPECIFICATION (FROZEN VERSION V3.0).md` |
| Level D2 | `Architecture docs/SERIE-B/LEVEL D2: FRONTEND PLATFORM MAPPING SPECIFICATION (VERSION V2.0).md` |
| SRPF | `Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` |
| NOP-UXD-001, NOP-BPA-001, NOP-IP-001, NOP-HANDOVER-001, NOP-AMEND-001 (v3.1.3), NOP-AMEND-002 (v3.1.4), NOP-AMEND-003 (v3.1.6) | Các file tương ứng trong `NOP/` (đường dẫn đầy đủ tại [README Mục 4.1](./README.md)) |
| MFO Screen 2.3 | `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-SCREEN-DESIGN-V2.3.md` (Final Frozen, 29/11/2026) |
| MFO Screen 2.0 | `BFA/MFO/PLAN-MFO-2026-SCREEN-DESIGNV-2.0-Final-frozen.md` (Final Frozen, 26/11/2026; bản trước của Screen 2.3, dùng để tham khảo) |
| MFO FE 2.1 / FE 2.0 | `BFA/MFO/MFO-FE-DOCTRINE-2.1-20261012.docx` / `BFA/MFO/MFO-FE-DOCTRINE-2.0-20261012.docx` |
| MFO Patch 2.1.1 | `BFA/MFO/MFO-FE-PATCH-PLAN-2.1.1-20261012.docx` |

#### 3.4.1. (a) Elder Support / Elder-First UX

**Nguyên tắc chung.** ACXD Mục 9 yêu cầu ưu tiên khả năng tiếp cận của con người: rào cản bằng không cho người cao tuổi (**Elder-First UX**) qua tương tác tự nhiên, ủy quyền tin cậy và chống thao tác sai, đồng thời tối ưu nén dữ liệu cho thiết bị di động (**Mobile-First**) theo mặc định. Vision V3 Mục 3 và Mục 7 yêu cầu luồng giao diện đơn giản hóa tối đa, giảm gõ phím, ưu tiên giọng nói và hiển thị trực quan cô đọng. KPI 2 tại Vision V3 Mục 8: thành viên trên 70 tuổi tự tra cứu bằng giọng nói được tên, mộ phần hoặc ngày giỗ của một cụ tổ.

**SRPF.** Bất biến 9 (Mục 4): UI của mọi Process thuộc SRPF phải tuân thủ Elder Support (Voice + `audioHelpButton` / `voiceHelpButton`); Mục 2 ghi Elder Support là bắt buộc với mọi UI thuộc SRPF. Mục 9.5 chi tiết hóa:
- Chữ lớn, tương phản cao, nút bấm lớn (mobile-first).
- Mọi thông báo (chỉ dẫn, cảnh báo, lỗi) phải đọc to được; người dùng tự kích hoạt để nghe hướng dẫn bất cứ lúc nào.
- Mỗi Page/Form/Report luôn có `audioHelpButton` (hướng dẫn tổng quan); các nhóm thông tin có `voiceHelpButton` riêng.
- Tham khảo pattern của Register Process (`ElderAssistButton`, feature `elder-doctrine`).

| Khía cạnh | NOP | MFO | Kiến trúc chung / tiến trình cũ |
| :--- | :--- | :--- | :--- |
| Chữ và kích thước | `src/styles/nopDesignTokens.js`: body **17px**, label **15–16px Bold**, nút bấm **≥ 52px**, ô nhập **≥ 48px**; màu chủ đạo `#1D4ED8` / `#1E3A8A`, nền khóa `#F1F5F9`, viền mở sửa `#D97706`, Diff Highlight `#DBEAFE` (NOP-UXD-001 Mục 1). NOP-AMEND-001 v3.1.3 (phần đầu, Mục 1.1), NOP-AMEND-002 và NOP-AMEND-003 giữ chuẩn Elder-First ≥ 17px. AMEND-001 v3.1.3 Mục 1.1 mô tả nhóm người cao tuổi là 55–85 tuổi; ba amendment đều ghi tiêu chuẩn tuân thủ **WCAG 2.1 AA Elder-First**. | Screen 2.3 áp dụng **WCAG 2.1 AA**; cỡ chữ chính **≥ 16px**, vùng chạm tối thiểu **44px × 44px**, khoảng cách `gap-3` (Mục 3 điểm 1, 4). FE 2.1: "Chữ lớn, nút lớn, có nghe" (Mục 3.2), nút cao ít nhất **48px** (Mục 4.1); nút Đóng của alarm cao ít nhất 48px (Patch 2.1.1 Mục 3). | Level D2 Mục 5: đọc `AccessibilityProfile` từ bộ đệm để áp font Large/Extra Large và High Contrast mà không tải lại app. Level C Mục 3: `AccessibilityProfile` gồm `FontSizeMode` (`STANDARD`, `LARGE`, `ELDER_ACXD`), `VoiceInteractionEnabled`, `HighContrastEnabled`. AI & Elder Mục 3.1 Capability 3: phát hiện rung tay, timeout, thao tác lặp lại để tự điều chỉnh font lớn và độ tương phản theo User Preference gốc. |
| Tương phản và truyền nghĩa | NOP-UXD-001 nêu mã màu nhưng không nêu tỷ lệ tương phản. | Không dựa vào màu để truyền nghĩa (FE 2.1 Mục 4.2). | Level D2 Mục 11: chế độ chuẩn WCAG AA; chế độ `ELDER_ACXD` dùng Pure Black & Pure White / Stark Yellow, tương phản **≥ 7:1**, giãn cách rộng hơn (`space_sm` 16px, `space_md` 24px so với 8px, 16px), bỏ đổ bóng và dùng viền tương phản. Mục 12: CI/CD phải bảo đảm **100%** nút nhấn đạt tương phản ≥ 7:1 và hỗ trợ Screen Reader; Mục 13 điểm 5 yêu cầu sinh kèm nhãn Accessibility. |
| Giọng nói | `SamfSpafWrapper` gắn `AudioHelpButton` ("🔊 Nghe hướng dẫn") và `ReadBackResultButton` ("🔊 Nghe lại chi tiết kết quả đã nhập") (NOP-UXD-001 Mục 0, Mục 1). **Mọi trang/form** phải có hai nút này (NOP-HANDOVER-001 Mục 2 điểm 7). PR3 rà soát kèm Diff Highlight và Read-Back TTS (NOP-BPA-001 Mục 2; NOP-IP-001 UAT-08). | Mỗi Card có nút **[Nghe]** (TTS); đầu các màn hình 1A, 1B, 2 có nút [Nghe] (Screen 2.3 Mục 2.1–2.3, Mục 3 điểm 3). Mọi alarm được đọc **một lần** khi mở và có nút Đóng (FE 2.1 Mục 4.2, Mục 5; `BFA/MFO/MFO-DOCTRINE-3.0-20261013.docx` Mục 9). | AI & Elder Mục 3.1 Capability 2, ADR-01: chuyển giọng nói của người cao tuổi (kể cả phương ngữ, khẩu âm già) thành ý định logic và chuyển sang `Stateful Wizard API`. Mục 7 INV-03: **cấm lưu âm thanh giọng nói thô** trên hạ tầng đám mây. Mục 8: khi LLM Cloud ngoại tuyến, chuyển sang Offline Edge-AI Module. |
| Ngôn ngữ dễ hiểu | Tiếng Việt phổ thông, xưng **"Bác"** theo từ điển EGAL-CED; **tuyệt đối không hiển thị mã HTTP kỹ thuật thô** cho EU (NOP-UXD-001 Mục 1). Thiếu thông tin thì nút nộp bị khóa và liệt kê chính xác các trường còn thiếu ngay bên dưới bằng chữ ≥ 17px (NOP-AMEND-002 Mục 3.1 điểm 3). | Không dùng thuật ngữ kỹ thuật; cấm hiện `tem`, `payload`, `staging`, `xưởng`, `attempt`, `correlation`; viết "khung đã duyệt", không viết `plan_ok`. Mọi mã lỗi đi qua một bảng, một mã một câu (FE 2.1 Mục 3.3–3.4, 4.2–4.4, 7–9). Screen 2.3 Mục 4 có từ điển nhãn; giá trị rỗng hiện "Chưa rõ", "Chưa có thông tin" hoặc "—", cấm hiện `null` / `undefined`. | Tiến trình cũ: `Doctrines docs/Onboarding/FE-OP-MEMBER_PROMOTE-2026-08-16.md` Mục 3.4–3.5 quy định 4 thành phần `AudioHelpButton`, `AttentionZone`, `ZoneVoiceButton`, `FormErrorSpeaker` (chỉ đọc lỗi đã chuyển thành câu thân thiện, không đọc nguyên văn lỗi BE); không hiện mã trạng thái thô như DRAFT/SUBMITTED. |
| Thông báo và cảnh báo | **Cấm Toast tự tắt.** Ba kênh: (1) `FieldInlineFeedback` ngay dưới ô lỗi; (2) `PageStatusBanner` bền vững đầu trang; (3) `BlockingDecisionModal`, dạng **Bottom-Sheet** trên Mobile (< 768px), khóa cuộn (`scroll-lock`) và tự focus vào ô lỗi sau khi đóng (NOP-UXD-001 Mục 1). | Screen 2.3 Mục 0, Mục 3 điểm 4: cấm toast tự tắt cho thông báo trọng yếu; dùng `ElderAlertOverlay` (khoảng **3/4** màn hình, làm mờ nền, nút **[Nghe]** và **[Đã hiểu]**) hoặc `InlineNoticeBanner`. FE 2.1 Mục 5: không dùng toast cho người dùng cuối; alarm khoảng **hai phần ba** màn hình, lớp trên cùng, mỗi lần một alarm, alarm mới thay alarm cũ, có nút Đóng. | Level D2 Mục 9.2: **cấm** popup Alert Dialog gây nhiễu cho người già; lỗi hiển thị **inline**, cỡ chữ tối thiểu **20pt**, nền cảnh báo tương phản cao, nút "Thử lại một chạm" tối thiểu **48dp × 48dp**, đọc bằng `Voice Reader Adapter` nếu bật trợ năng. `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-V3.0.md` Mục 4.3 giao lát WP-U5L-03 đồng bộ giao diện theo Screen 2.3, giữ Mobile-First, Collapsible Card và No Toast Policy. |
| Dẫn từng bước, giảm tải nhận thức | Pre-NOP hỏi đáp đời thường: Câu 0 → Câu 1 → Câu 2 → Câu 3 → Câu n, sau đó sinh FTBD dạng **Vertical Row Accordion**, đánh số Mục I → Mục I.1 → Mục I.1.1, bỏ từ "Nhóm". Chỉ một hồ sơ chưa duyệt và điều hướng thẳng vào hồ sơ đó, để người dùng không phải chọn giữa nhiều bản nháp (NOP-UXD-001 Mục 0; NOP-IP-001 UAT-09). Cho người dùng mới khai báo trước, xác thực sau tại PR3-Gate để giảm rời bỏ của người cao tuổi (NOP-AMEND-001 v3.1.3 Mục 1.2–1.3). | Card gập, mặc định thu nội dung phụ; mỗi người một tờ đang mở, tự chọn tờ đang mở (FE 2.1 Mục 4.1, 6, 10). Chế độ Adaptive Two-Gate cho phép người cao tuổi nhập đủ cả khung và chi tiết ngay từ đầu, sau Cửa 1 tự chuyển Cửa 2 mà không phải trình lần nữa (`BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` Mục 1.2). Màn hình Cửa 1 thu gọn thông tin chi tiết cá nhân để Trưởng chi / Elder tập trung vào khung quan hệ và điểm neo (Screen 2.3 Mục 6 điểm 3). | Product Arch Mục 6.1 (Fault-Tolerant Human Interaction): cho phép lưu tạm (Draft), khôi phục tiến trình (Resume) và ủy quyền tin cậy (Trusted Delegate). ACXD Mục 7: đơn giản hóa phê duyệt, lưu tạm tiến trình khi thao tác nhầm; mọi phê duyệt phải sinh Business Ledger Entry. |
| Khai hộ | `CTX-03` (`PROXY_REGISTER`): EEU khai hộ người thân. Khai hộ **chỉ mở cho EEU** đã gắn ít nhất một member; **cấm Guest** khai hộ (NOP-BPA-001 Mục 1 INV-NOP-01; NOP-IP-001 UAT-01). EEU khai qua nhánh (a) được lưu nháp lên máy chủ (NOP-AMEND-001 v3.1.3 Mục 2). Tài liệu NOP không giới hạn `CTX-03` riêng cho người cao tuổi. | Khai hộ nhiều người trên cùng DRAFT phải dùng khóa lạc quan; lệch `updated_at` trả `409 MFO_DRAFT_CONFLICT`, không ghi đè (`BFA/MFO/MFO-amendment-khai-ho-2026-10-04.docx` Mục 1). | Tiến trình cũ định nghĩa Guardian / Proxy là người tạo và quản lý hồ sơ thay người khác (người già/trẻ em), tự động thu hồi quyền khi chính chủ quay lại (`Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-03-BASELINE.md` Mục 0.0, 0.1 điểm 3). `DelegateMapping` chỉ cho người được ủy quyền thao tác trong phạm vi cấu hình (`Architecture docs/SERIE-B/[VOL II - 09] SECURITY & TRUST DOMAIN SPECIFICATION (REVISED V4.1).md` Mục 6.1). |
| Lịch sử bút phê và sửa lại | Khi `NEEDS_REVISION`, gộp hai khung đầu trang thành **một khung vàng**, có nút `Nghe hướng dẫn` và chip nhảy tới mục lỗi. Mặc định **đóng** toàn bộ Card Mục I–IV và III.1–III.5 khi tải trang; bấm chip thì mở Card rồi mới cuộn tới. Mỗi mục có bút phê phải có phản hồi ngay trong Card đó. Admin thấy lịch sử dạng timeline, mặc định 5 vòng gần nhất, có *Xem thêm* (NOP-AMEND-003 Mục 2 DELTA-11, DELTA-12; Mục 3; AC-AMEND-13). | Lịch sử là timeline card gập: vòng mới nhất mở trên cùng, vòng cũ thu gọn nhưng mở lại được; hiện thời điểm nộp, thời điểm thẩm định, bút phê tổng thể và bút phê từng đời; xem bản cũ ở chế độ chỉ đọc (FE 2.0 Mục IV.2; FE 2.1 Mục 12). Patch 2.1.1 Mục 7: lịch sử mặc định thu, gọi là "Lần trình"; soi lại mở lớp xem riêng, đóng lớp đó thì cây đang soạn còn nguyên. | Vẫn áp dụng ba hợp đồng UX tại Mục 3.1 và Fail-Closed tại Mục 4 của tài liệu này: được phép gập hoặc phân trang, nhưng không được làm mất đường truy cập tới bút phê của bất kỳ vòng trước nào. |

**AI và hỗ trợ khác.** AI chỉ đưa ra đề xuất bất biến; con người ra quyết định. AI không được tự sửa cây phả hệ, xóa dữ liệu hoặc phê duyệt (AI & Elder Mục 1, Mục 7 INV-01, INV-02, Mục 9 ADR-02). NOP có trang tùy chọn `/onboarding/connect` để Guest liên hệ CLAN_ADMIN trước khi khai; trang này không chặn luồng NOP và có thông báo dự phòng khi dòng họ chưa cấu hình kênh liên hệ (NOP-AMEND-003 Mục 2 DELTA-13, Mục 4). Về thông báo, `Architecture docs/SERIE-B/[VOL II - 07] COMMUNICATION & HONOR DOMAIN SPECIFICATION (REVISED V2.1).md` định nghĩa Simple Notification (Mục 4.1) và biên nhận một chạm cho người cao tuổi (Mục 6.3); xem thêm [04-GOVERNANCE-INVARIANTS.md Mục 7.2](./04-GOVERNANCE-INVARIANTS.md).

Tiền lệ lịch sử: `Doctrines docs/Ledgers/15-May-2026_EGAL_Architecture_Bible.md` PART VI Mục 6.1 nêu Q1/Q2 nhằm bảo toàn sự tự tin và tính dễ đoán của giao diện cho người cao tuổi. `Doctrines docs/Ledgers/7-Jun-2026 05_EGAL_25.x -Architecture Pivot .md` Mục 16 yêu cầu giảm tải nhận thức và không ép người dùng chọn kênh Telegram/WhatsApp/Zalo khi đăng ký.

**Nghiệm thu NOP.** NOP-IP-001 Mục 2 **UAT-12** đo KPI Elder UX trên thiết bị di động: **≥ 85%** người cao tuổi tự hoàn thành, **≤ 8 phút**, **< 5%** bấm nhầm, **0** lần xuất hiện Toast tự tắt. Đây là chỉ tiêu nghiệm thu được đặt ra, không phải kết quả đo thực tế.

#### 3.4.2. (a) Mobile-First & Responsive UX

| Khía cạnh | Quy định theo nguồn |
| :--- | :--- |
| Viewport và bố cục NOP | Base Viewport **360px**, mặc định **1 cột dọc**, mở rộng khi **≥ 768px** (NOP-UXD-001 tiêu đề, Mục 1). NOP-UXD-001 chỉ nêu một mốc 768px. |
| Viewport và bố cục MFO | "Màn hình làm cho điện thoại trước"; một cột; không bảng ngang; không đặt nhiều nút trên một hàng nếu không vừa màn; danh sách tờ trên `/op` là dropdown, không phải bảng nhiều cột (FE 2.1 Mục 3.1, 4.1). Screen 2.3 Mục 3 điểm 1 dùng bố cục một cột **360px–390px**, cấm cuộn ngang bảng nhiều cột, **cấm phụ thuộc hover**; Mục 2.5 giữ thiết kế một cột dọc cho `EntityResolutionWizardPage` và `CanonicalRedirectBanner`. |
| Nút điều hướng và thanh hành động | NOP: nút "✓ Lưu & Sang việc tiếp theo →" và cặp nút "← Quay lại" / "✕ Thoát" **nhân đôi ở cả đầu trang lẫn cuối trang** (NOP-UXD-001 Mục 0). MFO Screen 2.3 Mục 2.1–2.3 đặt **Sticky Bottom Bar** cho lưu nháp / trình duyệt (EU) và trả về / duyệt (Cửa 1, Cửa 2); Mục 3 điểm 2: mọi thanh `sticky bottom-0` đi kèm `pb-28` cho vùng nội dung phía trên. Screen 2.0 Mục 3.1 gọi đây là **Thumb-Zone Action Bar** và thêm khoảng đệm an toàn `pb-[env(safe-area-inset-bottom)]`. |
| Trạng thái mặc định của Card | MFO Screen 2.3 Mục 3 điểm 3: mọi Card có nút Thu gọn / Mở ra (≥ 44px) và nút [Nghe]; **Card cảnh báo luôn mặc định mở**. Card kiểm tra điều kiện & cảnh báo Reuse EM ở Cửa 2 cũng mặc định mở (Mục 2.3). |
| Thẩm định trên màn hình nhỏ | MFO Cửa 1: sơ đồ, tóm tắt từng đời, đời tuyệt đối, hai nút duyệt và trả sửa, không có nút thứ ba; Cửa 2: hồ sơ đã khai và khung đối chiếu; tóm tắt của admin và người dùng dùng cùng nguồn diff theo đời (FE 2.1 Mục 11). NOP Admin tại `/admin/approval` dùng **Form Đối chiếu Song song Hai Cột** cho ANC-2/3/4 (NOP-AMEND-002 Mục 2 DELTA-08); tài liệu này không mô tả cách trình bày form hai cột đó trên màn hình nhỏ. |
| Cây 5L và canvas | Screen 2.3: MFO hiển thị từng đời dưới dạng Collapsible Card (Mục 2.1–2.2). FE 2.0 Phần II và Mục III.1–III.3 mô tả giao diện theo trạng thái (`EDITABLE`, `READONLY`, `WORKBENCH`, `WORKBENCH_EDIT`…) và Active Form hai cột trên Canvas; Patch 2.1.1 Mục 6: bấm ô trên cây để mở form khai báo ngay trên cây. Các tài liệu tham khảo về cây gia phả: `Doctrines docs/Mobile Tools/TÀI LIỆU KỸ THUẬT TƯƠNG TÁC TRÊN MOBILE (FULLSTACK).md` (22/09/2026) Mục I–II: thay hover / context menu bằng Bottom Sheet, nút Ope1–Ope7 cao tối thiểu 48px, tự di chuyển và phóng to vào gia đình được chọn, xóa nút phải qua Confirm Dialog. `BFA/Reviews/HUONG-DAN-CHON-THU-VIEN-FE-MFO-MOBILE-FIRST-v1.0.0.docx` (khuyến nghị kiến trúc 1.0.0) Mục 6–7: mobile là chế độ chính, mặc định tập trung vào người được chọn và nhánh liên quan, không bắt người dùng đọc toàn cây ở tỉ lệ nhỏ; pan/zoom chỉ hỗ trợ; nút "Vừa màn hình", "Về M", "Đời trước/sau"; tôn trọng reduced motion, vùng chạm tối thiểu 44px, focus bàn phím, `aria-label`; đa hôn phối dùng Tabs View. `BFA/Reviews/KẾT LUẬN LỰA CHỌN CÔNG CỤ & THƯ VIỆN FRONTEND CHO CANVAS MFO 5L MOBILE-FIRST.docx` (Approved Architecture Spec, 01/10/2026) Mục 2.3, 3.1–3.2 chọn React Flow + Dagre + `react-aria-components`; thư viện đồ họa chỉ hiển thị, Backend giữ SSOT về đời và thứ tự. |
| Lưu nháp và mất mạng trong NOP | Khi rớt mạng, lưu an toàn vào `sessionStorage` (NOP-IP-001 Mục 2 UAT-11). NOP-AMEND-001 v3.1.3 Mục 1.3, Mục 3 DELTA-02: nhánh (c) chưa xác thực tự động lưu tạm vào `sessionStorage` để không mất dữ liệu khi tải lại trang, **không** ghi DB và không đổi thiết bị giữa chừng được; nút lưu lên máy chủ bị khóa kèm giải thích ≥ 17px. Nhánh (a) và `CTX-06` được lưu nháp lên DB. |
| Lưu nháp và xung đột trong MFO | Lưu nháp và tạo khung gửi `updated_at`; nếu lệch thì báo alarm và tải lại trang (FE 2.1 Mục 13). Các tài liệu MFO Screen 2.3 và FE 2.1 không mô tả hàng đợi đồng bộ ngoại tuyến. |
| Kiến trúc frontend chung Level D2 | Mục 4: pipeline 10 bước gồm kiểm tra Pure UX FSM → Accessibility Style Modifier → cache → Offline Queue → Network Guard (< 100KB Payload) → API Gateway → … → đồng bộ nền. Mục 5: `useElderUXStateMachine` tách trạng thái tương tác khỏi nghiệp vụ; mutation offline vào Offline Queue kèm Vector Clock và **cấm LWW**; response vượt 100 KB thì ném `CLIENT_PAYLOAD_EXCEEDED`. Mục 6: Ledger **chỉ hoạt động trực tuyến**. Mục 10: trạng thái đồng bộ `LOCAL_ONLY` → `QUEUED` → `UPLOADING` → `WAIT_SERVER_ACK` → `MERGED` → `DONE`. Mục 11: không hardcode tham số giao diện, dùng Design Tokens Matrix. Mục 12: First Paint **< 1.5s** trên thiết bị phân khúc thấp, chuyển màn **< 250ms**, RAM mỗi màn hình **< 80MB**. Level D2 **không** quy định breakpoint theo chiều rộng màn hình. |
| Dữ liệu gửi xuống di động | Product Arch Mục 7 ADR-04: API Query trên GraphQL Gateway dùng Cursor Pagination, cấm Offset Pagination, từ chối phản hồi vượt **100 KB**; ADR-05 dùng projection tinh gọn. AI & Elder Mục 6.4, ADR-07: danh sách đề xuất AI trên di động chỉ gồm `proposal_id`, `type`, `confidence_score`, `status`, `short_description`, có phân trang Cursor. Product Arch Mục 6.6: khi mất mạng hoặc tắt ứng dụng, Resume Workflow API nạp lại phiên nhập liệu. |

Tiến trình cũ còn có quy chuẩn riêng: `Doctrines docs/Onboarding/New RP&OP/implementation_plan_phase2_fe_FROZEN.md` (nhãn đầu file v1.8-FROZEN, lịch sử sửa đổi v1.9 ngày 22/11/2026) Mục 0 ưu tiên viewport **375px**, nút cao tối thiểu 48px, form dài chia tối đa 3 bước, font tối thiểu 16px (ưu tiên 18px), tương phản WCAG AA ≥ 4.5:1, cấm tooltip cho nút disabled, chỉ dùng `PersistentMessageBanner`, và khi nhận 409 / 429 phải giữ nguyên nội dung đã nhập và hiện nút "Thử lại". `FE-OP-MEMBER_PROMOTE-2026-08-16.md` Mục 3.3 dùng `max-w-[480px]`, card và nút lớn.

#### 3.4.3. (a) Giới hạn của các nguồn

- Không tìm thấy thư mục doctrine riêng `Doctrines docs/UX/` hoặc `Doctrines docs/Frontend/`. `Doctrines docs/27-Jun-2026 EGAL Technical Architecture Handbook V3.md` không nhắc Elder, Mobile-First hay Responsive.
- `NOP-UXD-001` (cả `.md` và `.docx`) hiện chỉ có Mục 0 và Mục 1; các quy định UI khác nằm rải rác ở NOP-BPA-001, NOP-IP-001, NOP-HANDOVER-001 và các amendment.
- Không nguồn nào trong các tài liệu đã đọc định nghĩa riêng một luồng khai hộ chỉ dành cho người cao tuổi trong NOP.

#### 3.4.4. Khác biệt giữa các tài liệu nguồn

| Mã | Chủ đề | Khác biệt |
| :--- | :--- | :--- |
| UX-D01 | Cỡ chữ | NOP body 17px, label 15–16px Bold, giải thích ≥ 17px (NOP-UXD-001; AMEND-001/002/003). MFO Screen 2.3: chữ chính ≥ 16px. Level D2: lỗi tối thiểu 20pt. FE phase 2 của tiến trình cũ: tối thiểu 16px, ưu tiên 18px. |
| UX-D02 | Kích thước nút / vùng chạm | NOP: nút ≥ 52px, ô nhập ≥ 48px. MFO FE 2.1: nút ≥ 48px. MFO Screen 2.3: vùng chạm ≥ 44px × 44px. Level D2: nút thử lại ≥ 48dp × 48dp. |
| UX-D03 | Tương phản | NOP amendments và MFO Screen 2.3: WCAG 2.1 AA. Level D2 Mục 11 ghi chế độ chuẩn WCAG AA và `ELDER_ACXD` ≥ 7:1, còn Mục 12 yêu cầu 100% nút nhấn ≥ 7:1. FE phase 2 tiến trình cũ: ≥ 4.5:1. |
| UX-D04 | Cách hiển thị lỗi, cảnh báo | NOP: 3 kênh, modal quyết định dạng Bottom-Sheet. MFO FE 2.1: alarm khoảng 2/3 màn hình. MFO Screen 2.3: overlay khoảng 3/4 màn hình hoặc inline. Level D2: cấm popup Alert Dialog, lỗi phải inline. FE 2.0 còn nhắc Toast (Mục I.1, I.2, V); tài liệu Mobile Tools 22/09/2026 dùng Sonner Toast. MFO Screen 2.0 chỉ cấm toast cho thao tác trọng yếu. |
| UX-D05 | Giọng nói | SRPF yêu cầu nút nghe trên mọi Page/Form/Report và nút riêng cho từng nhóm thông tin. MFO FE 2.1 chỉ nêu đọc alarm một lần; MFO Screen 2.3 có nút [Nghe] trên từng Card. AI & Elder hướng tới nhập liệu bằng giọng nói; NOP và MFO chủ yếu quy định đọc thành tiếng (xem SRPF-08 tại Mục 6.3). |
| UX-D06 | Trạng thái mở / đóng Card | NOP-AMEND-003: mặc định đóng **toàn bộ** Card khi tải trang. MFO Screen 2.3: Card cảnh báo luôn mặc định mở. FE 2.0 và FE 2.1: mở vòng lịch sử mới nhất; Patch 2.1.1: lịch sử mặc định thu. |
| UX-D07 | Bố cục và viewport | NOP: 360px, mở rộng ≥ 768px. MFO Screen 2.3: 360px–390px. FE phase 2 tiến trình cũ: 375px. FE 2.1 yêu cầu MFO một cột, trong khi Active Form của FE 2.0 Mục III.2.1 dùng hai cột; NOP Admin có form đối chiếu hai cột. |
| UX-D08 | Nền tảng và ngoại tuyến | Level D2 quy định React Native cho di động, React / Next.js cho web quản trị, hàng đợi offline SQLite. Tài liệu Mobile Tools ghi frontend là React 18 + Vite 5 + Tailwind CSS; FE phase 2 tiến trình cũ dùng React 18 + Vite 5 + JavaScript. NOP không ghi dữ liệu của Guest chưa xác thực vào DB trước PR3-Gate; không nguồn nào mô tả cách áp dụng hàng đợi offline của Level D2 cho trường hợp này. Hành vi tải lại trang khi 409 của MFO FE 2.1 khác với quy tắc giữ nội dung đã nhập của FE phase 2 tiến trình cũ. |
| UX-D09 | Thư viện canvas | `BFA/MFO/HandOver-MFO-W0-W3-B1-2026-09-24.md` Mục 2.2 ghi React Flow + Dagre là trái SSOT đồ họa + Elder. Các tài liệu BFA/Reviews ngày 01/10/2026 chọn React Flow; báo cáo `BFA/Reviews/Báo Cáo Đánh Giá Chất Lượng 10 File Frontend MFO Thực Tế.md` Phần 1 ghi frontend MFO thực tế dùng DOM HTML/Tailwind CSS Grid. Screen 2.3 trình bày 5 đời bằng Card. |

#### 3.4.5. (b) Điểm kiểm tra cho Bước 2 — Review code FE

Danh mục này chuyển các quy định trên thành việc cần kiểm tra. Với điểm có nhiều giá trị ở 3.4.4, ghi nhận giá trị thực tế trong code và đối chiếu riêng với từng nguồn áp dụng cho màn hình đó.

| Mã | Component / màn hình cần kiểm tra | Nội dung kiểm tra |
| :--- | :--- | :--- |
| UX-C01 | `src/styles/nopDesignTokens.js`, `SamfSpafWrapper.jsx`, các màn hình MFO trong `src/features/mfo/` | Mở ở 360px (NOP), 360px–390px (MFO Screen 2.3) và mốc 768px: giao diện mặc định một cột, không có bảng cuộn ngang, không có thông tin hoặc thao tác chỉ mở được bằng hover. Kiểm tra riêng form đối chiếu hai cột của Admin NOP và Active Form của MFO. |
| UX-C02 | Toàn bộ trang NOP và MFO, gồm trang EU, Admin và CLAN_ADMIN | Đo cỡ chữ body, label, lời giải thích nút bị khóa; đo chiều cao nút và ô nhập; kiểm tra khoảng cách vùng chạm theo bảng 3.4.1 và UX-D01, UX-D02. |
| UX-C03 | Nút, banner, trạng thái, diff | Đo tương phản thực tế; kiểm tra trạng thái không chỉ truyền nghĩa bằng màu; kiểm tra nhãn truy cập, focus bàn phím và chế độ chữ lớn / tương phản cao nếu có. |
| UX-C04 | `AudioHelpButton`, `ReadBackResultButton`, `features/elder-doctrine/**`, nút [Nghe] của MFO | Mỗi Page/Form/Report có nút nghe tổng quan; từng nhóm thông tin có nút đọc riêng; PR3 đọc lại đúng dữ liệu đã nhập; hướng dẫn, cảnh báo và lỗi đọc được; thao tác nghe không làm mất dữ liệu form; âm thanh giọng nói thô không bị lưu lên đám mây. |
| UX-C05 | `nopTerminology.js`, `FieldInlineFeedback`, `PageStatusBanner`, `BlockingDecisionModal`, `PersistentMessageBanner`, alarm MFO, `ElderAlertOverlay` | Không dùng toast tự tắt cho thông báo bị cấm; ghi nhận loại overlay và kích thước đang dùng; modal mobile của NOP là Bottom-Sheet, khóa cuộn và focus lại ô lỗi sau khi đóng. |
| UX-C06 | Toàn bộ văn bản hiển thị cho EU của NOP và MFO | Không hiện mã HTTP hoặc mã lỗi kỹ thuật thô, mã trạng thái thô, từ bị cấm của FE 2.1, `null` / `undefined`; nhãn lấy từ từ điển tập trung; nút bị khóa có lời giải thích trực tiếp bên dưới. |
| UX-C07 | `PreNopTriageWizard`, `FtbdAccordionBoard.jsx` | Luồng Câu 0 → Câu n → FTBD accordion đánh số đúng; người dùng có hồ sơ chưa duyệt được đưa thẳng vào hồ sơ đó; các nút lưu, quay lại, thoát có ở cả đầu và cuối trang. |
| UX-C08 | NOP `CTX-03`, MFO khai hộ | Guest không thấy và không dùng được chức năng khai hộ; EEU khai hộ được; nhiều người cùng sửa một bản nháp MFO không ghi đè lẫn nhau. |
| UX-C09 | `/onboarding/nop` khi `NEEDS_REVISION`, `/admin/approval`, `MfoProposalHistoryTimeline.jsx` | Khung vàng có nút nghe và chip mở Card trước khi cuộn; mọi vòng bút phê trước vẫn truy cập được trên điện thoại dù Card đang gập; ô phản hồi nằm ngay trong từng Card; xem bản cũ của MFO là chỉ đọc và không làm mất cây đang soạn; giao diện vẫn khóa hành động khi tải lịch sử thất bại (Mục 4). |
| UX-C10 | MFO `/op/mfo/plan`, màn hình duyệt Cửa 1 và Cửa 2 | Sticky Bottom Bar không che nội dung cuối trang (có `pb-28`); Card cảnh báo mặc định mở; kiểm tra cả cách nhập tuần tự và cách nhập đủ ngay từ đầu; Cửa 1 chỉ có hai nút duyệt và trả sửa theo FE 2.1. |
| UX-C11 | Canvas / cây 5L, `BottomSheet.jsx`, `MobileGenealogyTree.jsx` nếu được dùng lại | Chạm vào nút mở được chi tiết và thao tác; hủy thao tác phải gỡ nút và cạnh thật; người dùng quay lại được vị trí đang xem; xác định thư viện canvas thực tế đang dùng (UX-D09). |
| UX-C12 | Lưu nháp NOP và MFO | Ngắt mạng hoặc tải lại trang: NOP giữ dữ liệu trong `sessionStorage`, Guest chưa qua PR3-Gate không ghi DB; ghi nhận điều gì xảy ra với dữ liệu đã nhập khi MFO gặp 409 và tải lại trang; kiểm tra có gửi dữ liệu vượt 100 KB xuống di động hay không và đối chiếu với phạm vi của Level D2. |
| UX-C13 | Nghiệm thu trên thiết bị di động | Chạy NOP-IP-001 UAT-08, UAT-09, UAT-11, UAT-12; NOP-AMEND-003 AC-AMEND-13, AC-AMEND-16; MFO Patch 2.1.1 QA-01. Ghi số liệu đo thực tế riêng với chỉ tiêu của tài liệu. |

---

## 4. Quy tắc Fail-Closed khi thiếu lịch sử hoặc thiếu phản hồi theo từng mục

### 4.1. (a) Hiện trạng theo tài liệu nguồn

| Tình huống | Quy tắc nguồn | Nguồn |
| :--- | :--- | :--- |
| MFO trả về | Phải có ≥ 1 mục `REJECT`; "Bắt buộc có Bút phê tại mục bị từ chối hoặc Bút phê chung" | Đặc tả Chu trình 5L Mục 3 |
| MFO trả về / từ chối | `reject_reason` bắt buộc; không có reason thì không nhận | Tài liệu phê duyệt 04/10 |
| MFO | `MFO_REASON_REQUIRED` | Doctrine 3.0 Mục 8 |
| MFO duyệt khung | Mọi mục `ACCEPT`; chưa tick đủ các mục thì khóa nút; bắt buộc `granted_generation` | Đặc tả Chu trình 5L Mục 3, Bước 2 |
| MFO duyệt Cửa 2 | `UNDER_REVIEW`, `plan_ok`, `result_submitted` đều đúng | Tài liệu phê duyệt 04/10 |
| NOP nộp lại | Khóa nút `Lưu & Nộp hồ sơ` nếu thiếu giải trình của vòng hiện tại (FE) | AMEND-003 DELTA-12, AC-AMEND-14 |
| NOP / MFO phiên bản | 409 `DRAFT_VERSION_CONFLICT`; 409 `OPTIMISTIC_LOCK_CONFLICT` | DA-001; Doctrine 3.0 |
| Ledger | BPL cùng transaction với thay đổi nghiệp vụ | Prisma Usage Doctrine Mục 6.2 |

Nguồn **chưa** quy định: Backend NOP kiểm tra lại giải trình theo mục khi nộp lại (chỉ mô tả khóa nút ở FE); kiểm tra phản hồi theo mục trong MFO; hành vi khi không tải được lịch sử.

### 4.2. (b) Yêu cầu chuẩn NOMP bắt buộc

| Hành động | Backend chặn khi | Frontend chặn khi | Phản hồi |
| :--- | :--- | :--- | :--- |
| Admin trả lại (`NEEDS_REVISION` / trả sửa) | Không có mục nào bị đánh dấu cần sửa mà cũng không có bút phê chung; hoặc có mục bị đánh dấu `REJECT` / cần sửa mà mục đó không có bút phê **và** không có bút phê chung (giữ mức tối thiểu của nguồn); hoặc không ghi được vòng mới vào lịch sử | Chưa nhập bút phê theo điều kiện trên | Lỗi nghiệp vụ theo CED, `correlationId` bắt buộc; mã lỗi dùng lại mã nguồn nếu có (`MFO_REASON_REQUIRED`), nếu không thì Bước 2 ghi nhận là thiếu |
| EU nộp lại | Còn bất kỳ mục bút phê đang mở nào của vòng vừa bị trả mà chưa có phản hồi theo mục của EU; chỉ có nhận xét chung; thiếu hoặc lệch `draft_version` / `current_attempt` / `updated_at`; NOP quá `revision_deadline_at` | Còn mục chưa có phản hồi → khóa nút nộp, chỉ rõ mục còn thiếu | Thiếu phản hồi: lỗi kiểm tra dữ liệu (nhóm 400/422), mã lỗi chưa được nguồn định nghĩa; lệch phiên bản: 409 như nguồn; NOP quá hạn: `SOFT_REJECTED` |
| Admin duyệt | Lịch sử vòng thiếu hoặc không khớp vòng hiện tại (`revision_history[]` / `review_rounds[]` so với `round` / `current_attempt`); MFO còn mục chưa có quyết định hoặc còn mục `REJECT`; không ghi được BPL / `audit_logs` trong cùng transaction | Không tải được lịch sử hoặc dữ liệu quá khứ | Lỗi tải lịch sử: khóa nút duyệt / trả lại, báo lỗi rõ ràng; lỗi ghi ledger: rollback toàn bộ |
| Mọi vai trò mở hồ sơ | API lịch sử lỗi | Không được ẩn lỗi hay hiển thị hồ sơ như chưa từng bị trả; khóa các nút hành động thẩm định / nộp lại | Thông báo bền vững (không Toast tự tắt), có `correlationId` để tra cứu |

Nguyên tắc: thiếu lịch sử hoặc thiếu phản hồi theo mục thì **không** được đi tiếp bằng cách bỏ qua kiểm tra; hệ thống từ chối và báo rõ lý do.

---

## 5. Liên kết với Gap đã ghi nhận và Amendment liên quan

### 5.1. Gap liên quan

| Gap | Liên quan tới NOMP-07 | Điểm cần kiểm tra ở Bước 2 |
| :--- | :--- | :--- |
| G-12 *(Đã quyết định)* | **Đã chốt:** 6 trạng thái + 3 cờ (`plan_ok`, `result_submitted`, `result_ok`) làm chuẩn chính | Đối chiếu `schema.prisma` / API / FE theo chuẩn 6 trạng thái + 3 cờ |
| G-04, G-05 | `provisional_trees` và các mô hình cụm chưa neo | Có vòng trả lại / lịch sử bút phê cho cụm dự bị không |
| G-06 | `granted_generation` cho ANC-0 | Màn Cửa 1 hiển thị / chốt `granted_generation` (Hợp đồng 3 điểm iv) |
| G-11 | Gate 1 của CLAN_SETUP | ANC-ROOT có vòng Cửa 1 và lịch sử bút phê không |
| G-18 | "Sandbox" | Không liên quan trực tiếp; tránh nhầm trạng thái link `DRAFT` với trạng thái hồ sơ |
| G-19 | Khóa idempotency `op_case_id` | Trình lại / duyệt lại không tạo vòng trùng |
| G-21 | Tenant isolation S0.1 | API đọc lịch sử, bút phê, phản hồi chạy trong Tenant Context |
| G-24 | Ưu tiên amendment | Khi AMEND-003 (72h) khác IP UAT-10 (7 ngày), hoặc Doctrine 3.0 khác BPMN 1.7, cần người phê chuẩn chốt |
| G-27 | Multi-Home | Lịch sử và hàng đợi thẩm định theo `activeTenantId` |

Các điểm mới phát hiện khi lập NOMP-07, chưa có mã G riêng (đề xuất Bước 2 ghi nhận):
- NOP: "10 chuyển đổi trạng thái" không được liệt kê; `CHO_DUYET`, `PENDING_APPROVAL` chưa rõ là trạng thái hay nhãn.
- NOP: khóa mục bút phê `"Mục III"` và khóa phản hồi `"MUC_3"` khác dạng.
- NOP: AMEND-003 không nói lưu snapshot `registration_profile` theo từng vòng.
- MFO: chưa có phản hồi theo mục của người trình.
- MFO: `submission_history` được nhắc nhưng không có cấu trúc.

### 5.2. Amendment và đặc tả liên quan

| Tài liệu | Vai trò với NOMP-07 |
| :--- | :--- |
| `Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` | Khung vòng revision, Correlation, BPL |
| `NOP/NOP-BPA-001`, `NOP-DA-001`, `NOP-UXD-001`, `NOP-IP-001` (v3.1.0-FINAL-FROZEN) | Trạng thái, `draft_version`, 423, UI Elder-First |
| `NOP/NOP-AMEND-002` v3.1.4 | Bút phê tại chỉ mục khi trả `NEEDS_REVISION` |
| `NOP/NOP-AMEND-003` v3.1.6-FINAL | `revision_history[]`, giải trình 1-1, 72h, `SOFT_REJECTED`, `REOPEN` |
| `BFA/MFO/AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen.md` V1.2 | Cửa hứng không thay đổi dual-gate, audit; `mfo_flow_id` hiển thị cho Cửa 2 |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` | Máy trạng thái lô 5L |
| `BFA/MFO/MFO-DOCTRINE-3.0-20261013.docx` | 6 trạng thái + 3 cờ, `MFO_REASON_REQUIRED` |
| `BFA/MFO/MFO Core Lifecycle 2.0.md`, `MFO-CORE-2.0-AMENDMENT1-20261009.md` | SRPF `MFO_PLAN` / `MFO_RESULT`, ma trận chuyển trạng thái |
| `BFA/MFO/Đặc tả Chu trình Trình và Thẩm tra Khung 5L.md` | `init_scs`, `review_scs`, `review_rounds` |
| `BFA/MFO/AMEND-MFO-2026-04-ESAP-STAGING-SCHEMA-FINAL-FROZEN.md` | Staging tờ khai Cửa 2, `created_by_member_id` |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.3.md` | `provisional_trees` |

### 5.3. Danh mục kiểm tra Bước 2 theo hợp đồng BPM & dữ liệu UI

1. Liệt kê trạng thái và chuyển đổi thực tế của NOP (`nopStateMachine.service.js`) và MFO (`schema.prisma`, process definition SRPF); ánh xạ với Mục 1.
2. Kiểm tra `revision_history[]` (NOP) và `review_rounds[]` (MFO) được ghi append-only ở mọi lần trả lại, không bị ghi đè.
3. Kiểm tra Backend NOP có chặn nộp lại khi thiếu `guest_section_replies` theo từng mục, hay chỉ FE khóa nút.
4. Kiểm tra MFO có lưu phản hồi theo mục của người trình khi trình lại hay không.
5. Kiểm tra EU và Admin đều xem được bút phê các vòng trước ở vòng ≥ 2.
6. Kiểm tra màn Admin hiển thị phản hồi từng mục của EU, khác biệt trước/sau, và ngữ cảnh `user_member_links` / `profile_edit_grants` / `mfo_flow_id` / `granted_generation`.
7. Kiểm tra trả lại thiếu bút phê bị chặn; duyệt khi lịch sử thiếu / lệch vòng bị chặn; BPL ghi cùng transaction.
8. Kiểm tra FE khi API lịch sử lỗi: khóa hành động và báo lỗi rõ ràng.
9. Kiểm tra xung đột phiên bản khi trả lại / trình lại / duyệt (409).
10. Kiểm tra các API lịch sử chạy trong Tenant Context (S0.1) và theo `activeTenantId`.

---

## 6. Đối chiếu tuân thủ SRPF của tài liệu thiết kế NOP và MFO

Mục này chỉ đối chiếu **tài liệu thiết kế** tại thời điểm 2026-12-29; chưa kết luận về code BE/FE. Đã tìm `SRPF` / `Standard-Revision-Process` trong `NOP/`, `BFA/MFO/` và `Doctrines docs/`, gồm bản `.md`, `.docx` (kể cả tài liệu chỉ có `.docx`), HTML, XML, PDF, XLSX và ZIP có trong phạm vi. Một kết quả khớp trong `BFA/MFO/DOC-EGAL-MFO-2026-DRAFTING.md` chỉ nằm trong dữ liệu ảnh base64, không phải trích dẫn. Tài liệu thiếu quy định được ghi là **Không quy định**; điều đó không có nghĩa là code đang làm sai.

### 6.1. Tóm tắt các quy định & bất biến cốt lõi của SRPF v1.0

**Bộ tài liệu SRPF:**
- Chuẩn đối chiếu chính: `Frameworks/Standard-Revision-Process-Framework-SRPF-v1.0-Final.md` (ngày 2026-08-11). Tiêu đề ghi `1.0.0-Approved` và cuối file ghi `v1.0.0-Final`, nhưng bảng thông tin còn `VERSION: 1.0.0-Draft`, `STATUS: Draft – chờ phê duyệt`; bản PDF Final cũng giữ nguyên các dòng này. Bản Draft cùng thư mục có nội dung quy tắc giống bản Final.
- `Frameworks/SRPF-Architecture-Overview-Pseudo-code-v1.1.docx` (2026-08-11): lớp hiện thực, `STATUS` ghi "đã chốt quyết định review (chưa phải production code)", SSOT là SRPF Final. Bản `v1.0-Draft` cùng thư mục là bản trước đó.
- `Doctrines docs/Onboarding/HandOff-C6-OP-SRPF-Move-Correlation v1.0.0-FINAL.md` (2026-08-15, sau đây gọi tắt là **C6**): áp dụng SRPF cho tiến trình cũ NP&OP (`MEMBER_PROMOTE`, `MEMBER_JOIN`, `CLAN_SETUP`). C6 là tiền lệ kỹ thuật, không phải đặc tả NOP mới.

SRPF v1.0 áp dụng chung, "không giới hạn chỉ Onboarding" (Mục 1.2). Logic nghiệp vụ cụ thể do Process Definition cung cấp (Mục 1.3). Mục 11 cho phép thêm State / Action mà không phá vỡ tương thích và ghi "Process cũ không bắt buộc phải nâng cấp ngay (Q1)". Vì vậy, dùng tên trạng thái khác không tự động bị coi là **Lệch**; cần có ánh xạ sang trạng thái chuẩn.

**Mười bất biến bắt buộc — SRPF Mục 4** (kí hiệu **S1–S10** dưới đây theo đúng thứ tự đánh số của nguồn):

| Kí hiệu | Nội dung | Quy định chi tiết liên quan |
| :--- | :--- | :--- |
| S1 | "Một Action nghiệp vụ quan trọng = một Correlation_id duy nhất." | Mục 6, 10: `SUBMIT`, `RETURN_FOR_REVISION`, `APPROVE`, `REJECT`… sinh Correlation mới; "không dùng 1 C cho cả process dài". |
| S2 | "Mọi Correlation phải được ghi vào Business Ledger." | Mục 8: `business_process_logs` bắt buộc. Mục 9.3: ghi theo từng Action + Correlation; "Snapshot Doctrine (`target_name` đóng băng tại thời điểm sự kiện)". |
| S3 | "Communication (nếu có) phải đi qua Orchestrator và gắn với cùng Correlation." | Mục 8: Notification Orchestrator "Khuyến nghị mạnh". Mục 9.4: Orchestrator "persist-first + routing + delivery placeholder". |
| S4 | Mọi Process Instance phải có Entry Condition kiểm tra trước Action đầu tiên. | Mục 2: Entry Condition. |
| S5 | "Mọi Process phải khai báo rõ Terminal States." | Mục 5: `APPROVED`, `REJECTED`, `CANCELLED`, `EXPIRED`. |
| S6 | Quyền thực hiện Action phải được kiểm tra bởi Context Guard. | Mục 9.1: ghi actor + correlation trong mọi thao tác; không expose thông tin nhạy cảm trong response lỗi. |
| S7 | "Side-effect chỉ được thực hiện sau khi Action được chấp nhận (trong transaction)." | Mục 2: Side-effect là thay đổi dữ liệu nghiệp vụ sau khi Action thành công. |
| S8 | Nếu process hỗ trợ revision thì phải cho phép quay lại trạng thái có thể Submit lại. | Vòng `Submit → Return for Revision → Submit lại` (Mục 2). |
| S9 | UI phải tuân thủ Elder Support (Voice + `audioHelpButton` / `voiceHelpButton`). | Mục 9.5: chữ lớn, tương phản cao, nút lớn, mobile-first; mọi chỉ dẫn, cảnh báo, lỗi đọc to được; `audioHelpButton` mỗi trang; `voiceHelpButton` theo nhóm thông tin. |
| S10 | "Mọi lỗi phải đi qua Centralized Error Doctrine (CED)." | Mục 9.2: `createError` / `createBusinessError`; `CorrelationId` bắt buộc; dual-contract nếu cần tương thích FE. |

**Máy trạng thái và hợp đồng Process Definition (SRPF Mục 5–7):**
- Trạng thái trung gian: `DRAFT`, `SUBMITTED`, `UNDER_REVIEW`, `NEEDS_REVISION`. Chuyển đổi chính: `DRAFT → SUBMITTED → UNDER_REVIEW`; từ `UNDER_REVIEW` sang `NEEDS_REVISION`, `APPROVED` hoặc `REJECTED`; `NEEDS_REVISION → SUBMITTED`; bất kỳ trạng thái nào sang `CANCELLED` / `EXPIRED` tùy điều kiện. Process không cần Draft có thể bắt đầu từ `SUBMITTED` hoặc `UNDER_REVIEW`; process không hỗ trợ revision có thể bỏ `NEEDS_REVISION`. Sơ đồ đầy đủ ở Mục 1.1.
- Action chuẩn (Mục 6): `CREATE / START`, `SAVE_DRAFT`, `SUBMIT`, `START_REVIEW`, `RETURN_FOR_REVISION`, `APPROVE`, `REJECT`, `CANCEL`, `WITHDRAW`.
- Process Definition (Mục 7) khai báo 8 thành phần: `process_type`, `supported_states`, `supported_actions + transitions`, `entry_condition`, `context_guard`, `profile_validation_rules` (nếu có), `side_effects` khi đạt terminal state, `revision_supported`.
- Model tối thiểu (Mục 8): `business_process_logs`, cơ chế `correlation_id`, model lưu trạng thái Process Instance, Actor / Role context. SRPF v1.0 không bắt buộc tạo model mới.

**Chi tiết từ Architecture Overview v1.1:**
- Mục 0: `SAVE_DRAFT` không sinh Correlation. Chỉ hỗ trợ side-effect đồng bộ trong một transaction, không có saga / compensation. `BusinessLedgerWriter` ghi cả `business_process_logs` và `audit_logs`.
- Mục 4–5: tải Process Definition → tải instance → Context Guard → kiểm tra chuyển đổi → profile validation → transaction (Correlation, đổi trạng thái, side-effect, BPL + `audit_logs`) → commit → Communication **after-commit**.
- Mục 4–5 nêu các lỗi CED: `FORBIDDEN`, `INVALID_TRANSITION`, `PROFILE_INCOMPLETE`, `PROCESS.NOT_REGISTERED`, `PROCESS.ACTION_NOT_SUPPORTED`. Đây là điều kiện chặn; văn bản SRPF Final không dùng thuật ngữ "Fail-Closed".
- Mục 5.3 của chính tài liệu này cho `CorrelationFactory` ưu tiên dùng `actorContext.correlation_id` nếu đang cùng request, ngược lại sinh mới. Điểm này cần kiểm tra ở Bước 2 vì có thể xung đột với S1 nếu một request thực hiện nhiều Action.

**Phân tầng Correlation theo C6 Mục 4:** `C-root` định danh cả vòng đời hồ sơ (`onboarding_cases.correlation_id`, không đổi theo action); `C-action` định danh từng hành động và nằm trong `business_process_logs`, `notifications`, `audit_logs`. `C-action` không được ghi đè `C-root`. C6 Mục 7 ghi nhận hai điểm còn tồn tại của tiến trình cũ: mở OP không ghi BPL, và còn chỗ `throw Error` chưa qua CED.

**Những điều SRPF v1.0 không quy định trực tiếp:** SRPF Final không chuẩn hóa bút phê theo mục, phản hồi của EU theo từng mục, hay phiên bản nội dung hồ sơ. Mục 11 của SRPF nói về versioning của **framework**. Về lịch sử, SRPF chỉ nêu BPL (S2) và `target_name` đóng băng (Mục 9.3). Vì vậy, bảng đối chiếu lịch sử / bút phê ở Mục 6.2 dùng thêm yêu cầu đích của NOMP tại Mục 2–4 của tài liệu này, và được tách khỏi S1–S10.

### 6.2. Ma trận đối chiếu tuân thủ SRPF: NOP vs MFO

**Cách đánh giá:** **Đạt** = tài liệu quy định phù hợp; **Một phần** = có quy định phù hợp nhưng chưa đủ; **Lệch** = có quy định mâu thuẫn hoặc các trạng thái chưa nhất quán với nhau; **Không quy định** = tài liệu / bộ tài liệu đang xét không nêu. Bảng tổng hợp 6.2.1 xét **cả bộ** tài liệu của mỗi tiến trình; bảng 6.2.2 và 6.2.3 xét từng file.

#### 6.2.1. Tổng hợp theo từng bất biến

| Bất biến | NOP | MFO |
| :--- | :--- | :--- |
| **S1 — Correlation theo Action** | **Không quy định** trong luồng nộp / trả lại / duyệt. Chỉ `NOP/NOP_Amendment_DEDUP-Final.md` Mục 3.3 có `correlation_id` trong `audit_logs` của `UNLINK_USER`, không nói mỗi Action sinh C mới. | **Một phần.** `BFA/MFO/MFO Core Lifecycle 2.0.md` Phần 1 Mục VI và Phần 2 yêu cầu correlation cho chuyển dịch; Phụ lục nói SRPF cấp correlation cho "mọi hành động ngoại trừ SAVE_DRAFT". Các tài liệu MFO từ 13/10/2026 trở đi phần lớn không nhắc. `AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen.md` Mục 6.7 dùng `correlation_id` hoặc `op_case_id` làm khóa chống trùng. |
| **S2 — Business Ledger + snapshot** | **Không quy định** cho luồng chính. `NOP/NOP-IP-001_Implementation_and_Migration_Plan_v3.1_FINAL_FROZEN.md` Mục 0 chỉ liệt kê `audit/bpl.service.js` là tài sản tái sử dụng. DEDUP Mục 1.6 **Đạt một phần**: `audit_logs` và `business_process_logs` append-only khi merge / unmerge. | **Một phần.** Core Lifecycle 2.0 Phần 1 Mục VI và `BFA/MFO/Đặc tả Chu trình Trình và Thẩm tra Khung 5L.md` Mục 4–5 quy định BPL append-only. E2E IMPL V2.3 Mục 3.3 chỉ nhắc `business_process_logs` ở nhánh tự duyệt. |
| **S3 — Communication qua Orchestrator** | **Một phần.** Có thông báo: `NOP-BPA-001` Mục 2 (PR4), `NOP-AMEND-002` Mục 3.2, `NOP-AMEND-003` DELTA-14. Không nêu Orchestrator hay correlation. | **Một phần.** Core Lifecycle 2.0 Phần 2 nêu "Communication Hook". BPMN 1.7 Mục 6 gửi thông báo cho EU khi grant hết hạn. Không tài liệu MFO lõi nào nối thông báo với Orchestrator và cùng correlation. |
| **S4 — Entry Condition** | **Một phần.** `NOP-BPA-001` Mục 1–2 (INV-NOP-01, 02, 05, 06); `NOP-AMEND-001` v3.1.3 Mục 2–4 (PR3-Gate Fail-Closed). Chưa khai báo dưới dạng Process Definition. | **Một phần.** Single Active Pipeline (Core 2.0 Phần 1 Mục IV); `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` Mục 2; Unified 5L V3.2 Mục 3 INV-01..03; Handoff V1.2 Mục 6.5. |
| **S5 — Terminal States** | **Một phần.** `NOP-BPA-001` Mục 1 INV-NOP-06 liệt kê `APPROVED / SOFT_REJECTED / PERMANENT_REJECTED / CANCELLED`, nhưng `SOFT_REJECTED` có thể `REOPEN` (`NOP-AMEND-003` DELTA-10), chưa rõ trạng thái đích. Các trạng thái `CHO_DUYET`, `PENDING_APPROVAL`, `DISPUTED`, `MERGED` chưa được lập bảng ánh xạ. | **Một phần.** BPMN 1.7 Mục 5 đánh dấu rõ `APPROVED`, `CANCELLED`, `REJECTED`. Bộ tài liệu MFO có nhiều bộ trạng thái khác nhau (G-12). Core 2.0 ban đầu cho sửa `REJECTED`; Core Amendment 1 Mục 3 sửa thành Terminal. |
| **S6 — Context Guard** | **Một phần.** Chỉ Clan Admin APPROVE (BPA INV-NOP-03); Clan Admin / System Admin xử lý `DISPUTED` (INV-NOP-06); Guest bị cấm tìm member (AMEND-002 INV-NOP-07); DEDUP Mục 3.2–3.3 kiểm tra role và `tenantId`. Chưa có ma trận quyền cho mọi action. | **Một phần.** Đặc tả Chu trình 5L Mục 3 ghi tác nhân từng chuyển đổi; Unified 5L V3.2 Mục 4.4; E2E IMPL V2.3 Mục 3.3 `Maker != Checker`. Chưa nêu tenant context đầy đủ (G-21). |
| **S7 — Side-effect trong transaction** | **Một phần.** `NOP-DA-001` Mục 2 có "Transaction Nguyên tử khi APPROVE"; BPA INV-NOP-03 cấm ghi `members` trước APPROVE; `NOP-PATCH-PLAN - DEDUP-Final` Mục 1.4 bắt buộc một transaction cho Unmerge. Transaction APPROVE của DA-001 không liệt kê BPL. | **Một phần.** Core 2.0 Phần 1 Mục III.3 và Core Amendment 4 V1.1.0 Mục 4–5; E2E SPEC V2.3 Mục 5.3. Báo cáo `BFA/MFO/MFO-danh-gia-BE-FE-2026-10-10.docx` ghi nhận code lúc đó ghi sổ **trước** SRPF (bằng chứng lịch sử, cần kiểm tra lại). |
| **S8 — Vòng trả lại / nộp lại** | **Đạt.** `NOP-AMEND-002` DELTA-09, AC-AMEND-09; `NOP-AMEND-003` DELTA-10..14: `NEEDS_REVISION → SUBMITTED / CHO_DUYET`. | **Đạt** ở cả hai cửa theo Core Amendment 1 Mục 1–2 và BPMN 1.7 Mục 5. Riêng `provisional_trees` (E2E SPEC V2.3 Mục 4.2) không có trạng thái trả sửa. |
| **S9 — Elder Support** | **Một phần, gần đạt.** `NOP-UXD-001` Mục 1: chữ 17px, nút ≥ 52px, AudioHelp / ReadBack; `NOP-HANDOVER-001` Mục 2 điểm 7: mọi trang/form có AudioHelpButton. Không nêu đủ `voiceHelpButton` cho từng nhóm thông tin hoặc đọc to **mọi** cảnh báo / lỗi. | **Một phần.** `MFO-FE-DOCTRINE-2.1` Mục 3, 4.1–4.2 và `MFO-DOCTRINE-3.0` Mục 9: alarm được đọc một lần. Không quy định `audioHelpButton` trên mọi trang hay `voiceHelpButton` theo nhóm. |
| **S10 — CED** | **Một phần.** `NOP-UXD-001` Mục 1 và `NOP-IP-001` Mục 1 Slice 3 dùng EGAL-CED cho hiển thị. Không quy định mọi lỗi BE đi qua `createError` / `createBusinessError` kèm `CorrelationId`. | **Một phần.** `MFO-DOCTRINE-3.0` Mục 8 có bảng mã lỗi riêng, tự ghi "Bảng này là chỗ duy nhất của câu"; không nhắc CED hay `CorrelationId`. |
| **Process Definition (SRPF Mục 7)** | **Không quy định.** `NOP-DA-001` và `NOP-IP-001` dùng `nopStateMachine.service.js`; IP Slice 2 nói "10 chuyển đổi trạng thái" nhưng không liệt kê. | **Một phần.** Core 2.0 Phần 1 Mục II.1 đăng ký `MFO_PLAN` và `MFO_RESULT`; Core Amendment 1 có bảng chuyển đổi. Chưa file nào khai báo đủ 8 thành phần. |

**Bút phê, phản hồi theo mục và phiên bản hồ sơ (tiêu chí bổ sung của NOMP, không phải bất biến SRPF):**

| Tiêu chí | NOP | MFO |
| :--- | :--- | :--- |
| Bút phê theo mục | **Đạt** từ `NOP-AMEND-003` DELTA-11 (`revision_history[].admin_section_notes`); bản gốc chỉ có ghi chú phẳng bị ghi đè. | **Đạt** ở Cửa 1 theo Đặc tả Chu trình 5L Mục 2 (`init_scs`, `review_scs`, `review_rounds`). Tài liệu này đã bị Core 2.0 thay thế (Core 2.0 Phần 1 Mục VII). Core Amendment 1 chỉ ghi `admin_note`; Doctrine 3.0 Mục 8 có `MFO_REASON_REQUIRED`. |
| EU phản hồi theo từng mục | **Một phần.** DELTA-12 và AC-AMEND-14 khóa nút nộp trên UI; AC-AMEND-15 không nêu Backend từ chối khi thiếu. Khóa ví dụ lệch `"Mục III"` / `"MUC_3"` (AMEND-003 Mục 3). | **Không quy định.** Người trình sửa Canvas và trình lại (Đặc tả Chu trình 5L Mục 4, Bước 3–4). |
| Phiên bản / snapshot nội dung | **Một phần.** `draft_version` chống ghi đồng thời (DA-001 Mục 1–2); `registration_profile` được cập nhật mới 100% mỗi lần nộp, không nêu lưu bản cũ (AMEND-003 DELTA-10). | **Một phần.** `payload_snapshot` trong BPL (Core 2.0 Phần 1 Mục VI); `review_rounds`; khóa lạc quan `updated_at` (Core Amendment 3 Mục 8); FE Doctrine 2.1 Mục 12 đặt lịch sử chỉ đọc làm "Đích". |
| Không có `target_name` | Không tài liệu NOP / MFO nào trong `NOP/` và `BFA/MFO/` nhắc `target_name` của SRPF Mục 9.3. | Như NOP. |

#### 6.2.2. Từng tài liệu NOP

Trong bảng này, các file đều nằm trong `NOP/`. Không file nào trong `NOP/` trích dẫn SRPF.

| Tài liệu | Trích SRPF | Kết quả đối chiếu |
| :--- | :---: | :--- |
| `NOP/NOP-BPA-001_Business_Process_Architecture_v3.1_FINAL_FROZEN.md` (14/12/2026) | Không | **Một phần** S4–S7: INV-NOP-01..06, PR2–PR4; PR4 thông báo Ban Quản trị nhưng không có Orchestrator (S3 **Một phần**). S1, S2, S10: **Không quy định**. |
| `NOP/NOP-DA-001_Technical_Design_Architecture_v3.1_FINAL_FROZEN.md` | Không | S7 **Một phần** (Mục 2, transaction APPROVE); S4, S6 **Một phần** (Single Active Case Guard). Tiêu đề nhắc "State Transition Matrix" nhưng bản lưu trong repo chỉ có Mục 0–2, không có bảng ma trận. S1, S2, S3: **Không quy định**. |
| `NOP/NOP-IP-001_Implementation_and_Migration_Plan_v3.1_FINAL_FROZEN.md` | Không | S2 **Một phần** (chỉ tái sử dụng `audit/bpl.service.js`, Mục 0); S8 **Một phần** (UAT-10: "Vòng N<=3 / 7 ngày", khác hạn 72h của AMEND-003); S9, S10 **Một phần** (Slice 3). UAT 12 kịch bản không có tiêu chí correlation / BPL theo action. |
| `NOP/NOP-UXD-001_UI_UX_Standard_and_Wireframes_v3.1_FINAL_FROZEN.md` | Không | S9, S10 **Một phần** (Mục 1: design tokens, EGAL-CED, AudioHelp / ReadBack TTS). Các bất biến BE: **Không quy định**. |
| `NOP/NOP-HANDOVER-001_Implementation_Ready_v3.1.md` | Không | S7 **Một phần** (Mục 2 điểm 1: transaction cho thao tác đa bảng); S9 **Một phần** (điểm 7). Không chuyển giao yêu cầu SRPF cho bước lập trình. |
| `NOP/NOP-AMEND-001_v3.1.3_Deferred_Verification_and_Single_SPAF.md` (cùng v3.1.1, v3.1.2) | Không | S4 **Một phần**: PR3-Gate "Cloudflare Turnstile Fail-Closed", Single SPAF (Mục 3–4). S9 chỉ nhắc Elder-First. Bản v3.1.1 và v3.1.2 cũng không quy định S1–S3. |
| `NOP/NOP-AMEND-002_v3.1.4_Zero_Guest_DB_Search_and_Admin_SideBySide_Verification.md` | Không | S6 **Một phần** (INV-NOP-07); S8 **Đạt** (DELTA-09, Mục 3.2); S3 **Một phần** ("Guest nhận thông báo"). |
| `NOP/NOP-AMEND-003 v3.1.6-FINAL.md` (22/12/2026) | Không | S8 **Đạt**; bút phê và giải trình theo mục đầy đủ nhất trong NOP (Mục 2–3, 5). S3 **Một phần** (DELTA-14). S5 **Một phần**: hết 72h chuyển `SOFT_REJECTED`, không nêu BPL cho lần tự chuyển hoặc cho `REOPEN`. S1, S2: **Không quy định**; ví dụ `revision_history[]` Mục 3 không có `correlation_id`. |
| `NOP/NOP_Amendment_DEDUP-Final.md` (v1.5) và `NOP/NOP-PATCH-PLAN - DEDUP-Final.md` | Không | S2, S6, S7 **Một phần**: append-only (DEDUP Mục 1.6), quyền theo tenant (Mục 3.2–3.3), transaction Unmerge (Patch Plan Mục 1.4). S1 **Một phần**: chỉ unlink có `correlation_id`. S3 **Một phần**: Patch Plan Mục 1.5 gửi email/SMS sau commit nhưng không nêu Orchestrator. Unlink chỉ ghi `audit_logs`, không ghi BPL (DEDUP Mục 3.3 bước 7). |

#### 6.2.3. Từng tài liệu MFO

| Tài liệu | Trích SRPF | Kết quả đối chiếu |
| :--- | :---: | :--- |
| `BFA/MFO/MFO Core Lifecycle 2.0.md` (09/10/2026) | **Có** — Phần 1 Mục II, Phần 2 | S1, S2 **Một phần**; S4, S7 **Một phần**; S8 **Đạt**. Phần 1 Mục II: toàn bộ chuyển trạng thái hai Gate chạy trên SRPF, `MFO_PLAN` / `MFO_RESULT`. Mục II.2 để `REJECTED` là `EDITABLE`, khác SRPF (đã được Core Amendment 1 sửa). SQL minh họa BPL ở Mục VI.1 có `payload_snapshot` nhưng không có cột `correlation_id` hay `target_name`. Phụ lục Phần 2 Mục 1–2 mô tả Workbench tạo dữ liệu thật trước Cửa 2, khác nguyên tắc staging ở Phần 1; Core Amendment 4 sau đó cấm việc này. S9, S10: **Không quy định**. |
| `BFA/MFO/MFO-CORE-2.0-AMENDMENT1-20261009.md` | **Có** — Mục 1, kết luận | S5 **Đạt** cho `REJECTED` (Mục 3); S8 **Đạt** (Mục 1–2). Dùng `PENDING` thay `SUBMITTED`; Cửa 1 duyệt trực tiếp từ `PENDING`, không qua `START_REVIEW`. Đây là khác biệt cần ánh xạ, không phải vi phạm trực tiếp S8. S1–S3: **Không quy định**. |
| `BFA/MFO/MFO-CORE-2.0-AMENDMENT2-2026-10-10.docx` | Không | Chỉ đặc tả Active Form. S7 **Một phần**: Mục 3 không ghi `members` / `marriages`. Còn lại **Không quy định**. |
| `BFA/MFO/MFO-CORE-2.0-AMENDMENT3-2026-10-10.docx` | Không | S4, S6 **Một phần** (Mục 5, 8: giữ chỗ, 409 `MFO_HOLD_CONFLICT`, khóa `updated_at`). S5 **Một phần**: Mục 6 ghi hết hạn là "Đóng", không đặt tên trạng thái đích. S1–S3: **Không quy định**. |
| `BFA/MFO/MFO-CORE-2.0-AMENDMENT4-2026-10-11 V1.1.0.docx` (và V1.0.0) | Không | S4, S6 **Một phần** (Mục 3: API từ chối nếu thiếu `plan_ok`); S7 **Một phần**, S8 **Đạt**: Mục 5 một transaction khi duyệt Cửa 2, đóng tờ có "audit"; Mục 2.3 trả sửa mở lại staging. S1, S3: **Không quy định**. |
| `BFA/MFO/MFO-CORE-2.0-AMENDMENT5-20261012.docx` | Không | S4, S6 **Một phần**: chặn trình / duyệt khi thiếu khẳng định nội tộc, `MFO_CLAN_UNCONFIRMED` (Mục 2, 5). Mã lỗi không gắn CED. |
| `BFA/MFO/MFO-FE-DOCTRINE-2.0-20261012.docx`, `BFA/MFO/MFO-FE-DOCTRINE-2.1-20261012.docx` | Không | FE 2.0 Mục IV.1: mọi lần nộp, trả về, phê duyệt lưu `review_rounds` và BPL → S2 **Một phần**. FE 2.1 Mục 2 viện dẫn Core 2.0 nhưng không viện dẫn SRPF; S9 **Một phần**; Mục 3–4 tập trung mã lỗi nhưng không nêu CED; Mục 12 lịch sử theo vòng. |
| `BFA/MFO/MFO-DOCTRINE-3.0-20261013.docx` | Không | Mục 1 tuyên bố thay thế Core 2.0, Amendment 1–5 và FE Doctrine 2.0/2.1. S5 **Một phần** (Mục 3: sáu trạng thái, không có trạng thái hủy / hết hạn, trong khi vẫn cho xóa); `MFO_HOLD_EXPIRED` tồn tại ở Mục 8. S8 **Một phần** (có trả sửa); S9, S10 **Một phần** (Mục 8–9). S1–S3, S7: **Không quy định**. |
| `BFA/MFO/Đặc tả Chu trình Trình và Thẩm tra Khung 5L.md` (2026-10-07; đã bị Core 2.0 thay thế) | Không | S2 **Một phần**: BPL + Audit Log ở từng bước; chỉ Lát 2 ghi `correlation_id`. S5 **Một phần**; S6 **Một phần**; S8 **Đạt** (Mục 3). Mục 6 nhắc `mfo.ledger.js` phát sự kiện Communication Ledger nhưng không có hợp đồng. Bút phê theo mục chi tiết nhất trong MFO. |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-BPMN-V1.7.md` (29/11/2026) | Không | S5, S8 **Đạt** (Mục 5); S4, S6 **Một phần** (Mục 2, 4.4); S3 **Một phần** (Mục 6). S1, S2, S10: **Không quy định**. `Elder` ở Mục 4.4 là người được tham vấn, không phải Elder Support của UI. |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/AMEND-MFO-2026-01-UNIFIED-5L-SPEC-V3.2.md` | Không | S4 **Một phần** (INV-01..03), S6 **Một phần** (Mục 4.4). S1–S3, S8: **Không quy định** cụ thể trong file này. |
| `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/PLAN-MFO-2026-IMPLEMENTATION-V3.0.md` (bản cùng tên ở `BFA/MFO/`) | **Có** — Mục 0.1, 1.1, 1.2, 2.3, 6 | Giữ nguyên SRPF Engine & Audit Ledger (Mục 1.2). Mục 0.1 giải nghĩa SRPF là "Standardized Review Process Framework", khác tên chính thức "Standard Revision Process Framework". Mục 2.3: Adaptive Auto-Advance đổi trạng thái trong side-effect và ghi `submission_history`, `audit_logs`; không nêu BPL hay correlation riêng → S1, S2 **Một phần**. |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1.md`, `...-SPEC-V2.2.md`, `...-SPEC-V2.3.md` | Không (cả 3) | V2.1 Mục 5.3 có `NEEDS_REVISION`; V2.2 ghi kế thừa & thay thế V2.1; V2.3 tích hợp review của V2.2. V2.3: S6, S7 **Một phần** (Mục 5.3); `provisional_tree_status` không có trạng thái trả sửa (Mục 4.2) → vòng sửa của cụm dự bị **Không quy định**. S1, S3: **Không quy định**. |
| `BFA/MFO/PLAN-MFO-2026-UNIFIED-E2E-IMPL-V2.1-FINAL.md` (kèm `...-V2.1-WITH-GAP.md`), `...-IMPL-V2.2-FINAL.md`, `...-IMPL-V2.3-FINAL.md` | Không (cả 4) | V2.1, V2.2 chỉ vẽ nhánh "Trả lại" trên sơ đồ. V2.2 Mục 3.2 ghi `audit_logs` & `business_process_logs` khi duyệt tiến trình cũ. V2.3 Mục 3.3: S6, S7 **Một phần**; BPL chỉ được nêu rõ cho trường hợp `self_approved: true` → S2 **Một phần**. S1, S3: **Không quy định**. |
| `BFA/MFO/AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen.md` (26/12/2026) | Không | S4 **Đạt** ở cửa hứng (Mục 6.5, 6.8, 7 Fail-Closed); S6 **Một phần** (Mục 7 Maker ≠ Checker). S1, S2 **Một phần**: Mục 6.4 "Mọi handoff ghi log" có `correlation_id`, không nêu bảng và không nói sinh C mới; Mục 6.7 dùng correlation để chống trùng. |
| `BFA/MFO/AMEND-MFO-2026-04-ESAP-STAGING-SCHEMA-FINAL-FROZEN.md` (28/12/2026) | Không | Tài liệu schema. S4 **Một phần** (trường bắt buộc Cửa 2, Mục 2); S6 **Một phần** (quyền theo `created_by_member_id`). S1–S3, S5, S8–S10: **Không quy định**. |

**Tài liệu MFO khác có nhắc SRPF:** `BFA/MFO/HandOver MFO 09-Oct-2026 16H00.md` (phần Backend Files) ghi nhận đăng ký `MFO_PLAN`, `MFO_RESULT` vào SRPF; `BFA/MFO/MFO-danh-gia-BE-FE-2026-10-10.docx` Mục 2–4 ghi nhận các điểm chặn khi tích hợp SRPF. `PLAN-MFO-2026-SCREEN-DESIGN-V2.3.md` không nhắc SRPF.

**Về thời gian:** các tài liệu lõi NOP và MFO nêu trên đều có ngày ghi trong tài liệu **sau** SRPF 11/08/2026 (MFO từ 07/10 đến 28/12/2026; NOP từ 14/12 đến 22/12/2026; DEDUP không ghi ngày ban hành ở đầu file). Vì vậy, việc không trích dẫn SRPF trong các file này không thể giải thích bằng việc chúng có trước SRPF. `BFA/MFO/BFA-MFO-Doctrine-v1.2.0.md` (16/09/2026, đã superseded) cũng sau SRPF và không trích SRPF, dù có nhắc BPL và `correlation_id`. Việc code MFO dùng engine `srpf/` được ghi nhận trong chính tài liệu MFO (Core 2.0, PLAN V3.0); lần đối chiếu này chưa đọc code.

### 6.3. Các điểm lệch & thiếu sót trọng yếu cần kiểm tra ở Bước 2

| # | Điểm cần kiểm tra | Mức | Liên kết | Kiểm tra Bước 2 |
| :-: | :--- | :--- | :--- | :--- |
| SRPF-01 | **NOP không khai báo gắn với SRPF.** NOP dùng `nopStateMachine.service.js`; bộ tài liệu NOP ra đời sau C6 nhưng không nói kế thừa engine cũ ra sao. | Cao | G-20, G-24, Mục 5.3 điểm 1 | Xác định NOP có đăng ký Process Definition trong `shared/frameworks/srpf` hay chạy state machine riêng; đối chiếu 10 chuyển đổi của IP Slice 2 và đủ 8 thành phần SRPF Mục 7. |
| SRPF-02 | **Correlation theo từng Action bị bỏ trống hoặc dùng khác nghĩa.** C6 tách C-root và C-action; Handoff V1.2 Mục 6.7 dùng `correlation_id` hoặc `op_case_id` để chống trùng. Nếu mỗi Action sinh C mới, chỉ dùng C-action để chống trùng có thể tạo lô lặp; nếu dùng một C cho cả hồ sơ thì trái S1. | Cao | G-19, L-01, L-07, LC-02 | Chạy một hồ sơ qua nộp → trả lại → nộp lại → duyệt ở NOP và MFO; mỗi Action phải có C mới, có BPL; hồ sơ vẫn truy được bằng một định danh ổn định. Kiểm tra thêm `CorrelationFactory` tái sử dụng correlation của request. |
| SRPF-03 | **BPL không được quy định cho mọi Action.** NOP APPROVE (DA-001 Mục 2), hết hạn 72h và `REOPEN` (AMEND-003), MFO E2E IMPL V2.3 Mục 3.3 (BPL chỉ ở nhánh tự duyệt), Adaptive Auto-Advance (PLAN V3.0 Mục 2.3, chỉ nêu `audit_logs`). Không file nào nêu `target_name`. | Cao | L-06, L-07, L-10, LC-01, LC-03, LC-04, Mục 5.3 điểm 7 | Mọi chuyển dịch, kể cả tự động, ghi BPL + `audit_logs` cùng transaction; kiểm tra `target_name` và rollback khi ghi ledger lỗi. |
| SRPF-04 | **Thông báo không gắn Orchestrator / Correlation.** Cả NOP và MFO có gửi thông báo nhưng không nối với cùng C. | Trung bình | L-02, L-03, L-04, L-05, L-11, LC-05, LC-06 | Đối chiếu từng sự kiện thông báo: Orchestrator, persist-first, correlation khớp BPL, gửi sau commit. |
| SRPF-05 | **Nhiều bộ trạng thái và trạng thái kết thúc chưa rõ.** MFO có Core 2.0 / Doctrine 3.0 / BPMN 1.7 / `provisional_trees`; NOP có `CHO_DUYET`, `DISPUTED`, `SOFT_REJECTED` + `REOPEN`, `MERGED` + Unmerge. | Trung bình | G-04, G-05, G-12, G-14, G-24, Mục 5.3 điểm 1 | Lập bảng ánh xạ trạng thái thực tế sang SRPF Mục 5; xác định trạng thái nào là terminal; `REOPEN` đưa về đâu; cụm dự bị có đường trả sửa không. |
| SRPF-06 | **Side-effect có thể tách khỏi SRPF.** Lịch sử ngày 10/10/2026: `MFO-danh-gia-BE-FE-2026-10-10.docx` ghi "Ghi sổ \| Transaction riêng, trước SRPF". Các luồng auto-pass / bypass / auto-advance làm thêm chuyển dịch tự động. | Cao | G-11, LC-03, LC-04 | Kiểm tra Gate 2 hiện tại chỉ ghi sổ sau khi SRPF chấp nhận và trong cùng transaction; auto-pass Cửa 1, Bypass Gate 1, Adaptive Auto-Advance đều có guard và BPL. |
| SRPF-07 | **Context Guard và tenant.** SRPF Architecture v1.1 Mục 5.2 lấy ví dụ `CLAN_ADMIN` chỉ thao tác trên tenant của mình; tài liệu NOP/MFO ít khi nêu tenant context. | Cao | G-21, G-27, LC-07, Mục 5.3 điểm 10 | Kiểm tra guard theo vai trò, Maker ≠ Checker và `activeTenantId` cho từng action, gồm Multi-Home. |
| SRPF-08 | **CED và Elder Support không đầy đủ.** MFO Doctrine 3.0 có bảng lỗi riêng; NOP dùng EGAL-CED ở UI. MFO chỉ mô tả đọc alarm. | Trung bình | G-24, Mục 5.3 điểm 8 | Mọi lỗi BE đi qua CED và có `CorrelationId`; không lộ dữ liệu nhạy cảm; FE có nút nghe hướng dẫn và đọc được chỉ dẫn, cảnh báo, lỗi. |
| SRPF-09 | **Bút phê và snapshot hồ sơ** (yêu cầu bổ sung của NOMP). MFO chưa có phản hồi theo mục; NOP không lưu rõ bản `registration_profile` cũ; SRPF v1.0 không quy định chi tiết phần này. | Trung bình | Mục 5.3 điểm 2–6, 9; LC-09 | Kiểm tra lịch sử append-only, phản hồi từng mục, snapshot từng vòng và liên kết từ lịch sử vòng sang correlation của BPL. |
| SRPF-10 | **Ưu tiên tài liệu.** Doctrine 3.0 tuyên bố thay thế Core 2.0 nhưng không nhắc SRPF; các tài liệu 11–12/2026 lại tiếp tục dùng SRPF hoặc không nhắc. Chính SRPF Final còn metadata Draft. | Trung bình | G-12, G-24 | Người phê chuẩn xác nhận SRPF là chuẩn bắt buộc cho cả NOP và MFO hiện hành, và chốt tài liệu nào áp dụng khi xung đột. |

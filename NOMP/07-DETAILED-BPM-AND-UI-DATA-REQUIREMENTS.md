# 07 — BPM chi tiết và yêu cầu dữ liệu UI/UX: máy trạng thái, bút phê theo mục, lịch sử và phiên bản hồ sơ

[← 06](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [Chỉ mục](./README.md)

| Thuộc tính | Giá trị |
| :--- | :--- |
| Mã tài liệu | NOMP-07 |
| Ngày lập | 2026-12-29 |
| Phạm vi | Máy trạng thái NOP và MFO (kể cả vòng lặp trình ↔ trả lại ↔ duyệt lại), mô hình dữ liệu lịch sử, yêu cầu UI/UX theo vai trò, quy tắc Fail-Closed về lịch sử và phản hồi theo mục |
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

1. Không chọn bộ tên trạng thái thay cho G-12; Bước 2 xác định bộ đang dùng trong `schema.prisma` và API, rồi lập bảng ánh xạ giữa ba bộ.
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

Chuẩn Elder-First của NOP-UXD-001 (chữ ≥ 17px, 3 kênh phản hồi, cấm Toast tự tắt) và SRPF Mục 9.5 (Elder Support) áp dụng cho mọi thông báo lỗi ở Mục 4.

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
| G-12 | Ba bộ trạng thái MFO khác nhau | Bộ trạng thái trong `schema.prisma` / API; ánh xạ sang ngữ nghĩa vòng lặp Mục 1.5 |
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

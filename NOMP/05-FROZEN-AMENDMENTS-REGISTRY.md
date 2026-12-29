# 05 — Sổ đăng ký các Amendment liên quan NOMP

[← 04](./04-GOVERNANCE-INVARIANTS.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [06 →](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md)

Trạng thái trong bảng được chép **nguyên văn** từ chính tài liệu. NOMP không tự nâng hay hạ trạng thái của bất kỳ amendment nào.

## 1. Amendment của NOP

| Mã | Phiên bản / Trạng thái (nguyên văn) | Ngày | Nội dung chính ảnh hưởng NOMP | Đường dẫn |
| :--- | :--- | :--- | :--- | :--- |
| NOP-AMEND-001 | v3.1.1-AMENDED → v3.1.2-AMENDED → **v3.1.3-AMENDED** | — | Mô hình 3 nhánh đầu vào (a: EEU đã login qua HeaderSwitcher; b: EEU dùng chung tài khoản; c: tài khoản mới / Guest); xác thực sau tại PR3-Gate; khóa ghi DB trước xác thực; Single SPAF; DELTA-01..04 | `NOP/NOP-AMEND-001_v3.1.3_Deferred_Verification_and_Single_SPAF.md` |
| NOP-AMEND-002 | v3.1.4-AMENDED — "Phê duyệt Áp dụng (Approved for Implementation)" | 16/12/2026 | INV-NOP-07 (Zero Guest DB Enumeration & Admin Final Anchor Authority); 06 nhóm trường bắt buộc của người thân làm điểm neo; đối chiếu song song hai cột tại `/admin/approval`; 3 quyết định `CONFIRMED_ANCHOR` / `NEEDS_REVISION` / `DOWNGRADE_TO_ANC0`; DELTA-05..09. **DELTA-06 đảo nhãn ANC-2/ANC-3** (Gap G-01) | `NOP/NOP-AMEND-002_v3.1.4_Zero_Guest_DB_Search_and_Admin_SideBySide_Verification.md` |
| NOP-AMEND-003 | v3.1.6-FINAL | 22/12/2026 | Vòng lặp `NEEDS_REVISION` đa vòng 72h kèm `revision_deadline_at` (quá hạn → `SOFT_REJECTED`); `revision_history[]`; trang `/onboarding/connect`; thông báo Admin khi Guest nộp lại; DELTA-10..14 | `NOP/NOP-AMEND-003 v3.1.6-FINAL.md` |
| NOP Amendment DEDUP | v1.5 | — | DEDUP thành "cổng kiểm soát số 1" khi Admin duyệt; Soft Merge; Unmerge trong 72h (`409 UNMERGE_WINDOW_EXPIRED`, `409 UNMERGE_BLOCKED_MODIFIED_AFTER_MERGE`); `unlink-user` | `NOP/NOP_Amendment_DEDUP-Final.md`, `NOP/NOP-PATCH-PLAN - DEDUP-Final.md` |

Chuỗi kế thừa NOP: v3.1.0-FINAL-FROZEN (14/12/2026) → AMEND-001 v3.1.3 → AMEND-002 v3.1.4 → DEDUP v1.5 → AMEND-003 v3.1.6. Không có bản "v3.1.5" trong repo.

## 2. Amendment cửa hứng NOP → MFO

| Mã | Phiên bản / Trạng thái | Ngày | Nội dung chính | Đường dẫn |
| :--- | :--- | :--- | :--- | :--- |
| **AMEND-MFO-2026-02 — Cửa hứng NOP → MFO & Phân loại điểm neo rõ ràng** | **V1.2, STATUS: Frozen** | 2026-12-26 | Bảng ánh xạ 6 ANC → `mfo_flow_id` + `lotMode`; alias; thứ tự đọc `anchor_level ?? anchor_spec?.anchor_level ?? anchor_type`; Fail-Closed `INVALID_NOP_ANCHOR_LEVEL`; ANC-0 không bắt `resolvedAnchorMemberId` ở Gate 2; `GRANTED_GENERATION_REQUIRED`; idempotency theo `correlation_id` / `op_case_id`; persistence `mfo_flow_id`; đường neo sau cho cụm nổi ANC-0 | `BFA/MFO/AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen.md` (+ `.docx`) |

Ghi chú trạng thái: Mục 9 bước 8 của chính amendment này viết "Freeze amendment sau khi UAT", trong khi đầu và cuối tài liệu ghi "STATUS: Frozen". Xem Gap G-23.

**Trùng mã:** `AMEND-MFO-2026-02` cũng là mã của `AMEND-MFO-2026-02-ENTITY-RESOLUTION` (2.2, 2026-11-25). Xem Gap G-13.

## 3. Amendment và đặc tả MFO

| Mã | Phiên bản / Trạng thái | Ngày | Liên quan NOMP | Đường dẫn |
| :--- | :--- | :--- | :--- | :--- |
| AMEND-MFO-2026-01-CANVAS-LINK-EXISTING | 5.4 Final Frozen — "CHÍNH THỨC BAN HÀNH (APPROVED FOR IMPLEMENTATION)" | 2026-11-24 | Path A / Path B; cây nhỏ `small_trees` `CHO_GHEP`; Cycle Detection Fail-Closed | `BFA/MFO/AMEND-MFO-2026-01-CANVAS-LINK-EXISTING-5.4-Final-Frozen.md` |
| AMEND-MFO-2026-01-UNIFIED-5L-SPEC | 3.2 — "FINAL FROZEN (APPROVED FOR IMPLEMENTATION)" | 2026-11-29 | Single 5L Pipeline trên `proposals`; deprecate `small_trees`; `lot_mode`; `anchor_relation_type`; INV-01..08 | `BFA/MFO/MFO-UNIFIED-5L-SSOT-DOCS-V3-FINAL/AMEND-MFO-2026-01-UNIFIED-5L-SPEC-V3.2.md` |
| AMEND-MFO-2026-02-ENTITY-RESOLUTION | 2.2 — "CHÍNH THỨC BAN HÀNH (APPROVED FOR PHASE 1)" | 2026-11-25 | Hợp nhất thực thể khi `SAME_PERSON_AS_ANCHOR`; `SUPERSEDED` | `BFA/MFO/AMEND-MFO-2026-02-ENTITY-RESOLUTION-2.2-Final-Frozen.md` |
| AMEND-MFO-2026-03-AUTOMATED-SCORING | 2.1 — "TÀI LIỆU TIỀN TRẠM (CHỐT CHO PHASE 2)" | 2026-11-25 | Điểm trùng lặp gợi ý (ngưỡng ≥ 75 / 60) | `BFA/MFO/AMEND-MFO-2026-03-AUTOMATED-SCORING-V2.1-Final-Frozen.md` |
| **AMEND-MFO-2026-04-ESAP-STAGING-SCHEMA** | 1.0.0 — Status `FINAL-FROZENDRAFT` | 2026-12-28 | ESAP 15 trường (12 trường SPF lõi + `sibling_seq`, `child_order`, `is_anonymous`); Zero Re-entry từ `onboarding_cases.metadata.spaf` qua `getSeedContext()`; bắt buộc ghi `members.created_by_member_id` khi `approveResult` | `BFA/MFO/AMEND-MFO-2026-04-ESAP-STAGING-SCHEMA-FINAL-FROZEN.md` (+ `.docx`) |
| MFO-CORE-2.0-AMENDMENT1..5 | 09–12/10/2026 | — | Ma trận trạng thái Gate 1; tác vụ Active Form; giữ chỗ; SMP và `granted_generation`; `is_clan` | `BFA/MFO/MFO-CORE-2.0-AMENDMENT*.docx` |
| MFO-DOCTRINE-3.0 | 13/10/2026 — "Bản này là chuẩn duy nhất khi viết code và tài liệu MFO." | 13/10/2026 | Tuyên bố thay thế "MFO Core Lifecycle 2.0, Amendment 1 đến 5, MFO-FE-DOCTRINE-2.0, MFO-FE-DOCTRINE-2.1, MFO-FE-PATCH-PLAN-2.1 và 2.1.1"; 6 trạng thái + 3 cờ | `BFA/MFO/MFO-DOCTRINE-3.0-20261013.docx` |
| AMENDMENT R2 Khai hộ | 04/10/2026 | — | Khai hộ nhiều người trên cùng DRAFT, khóa lạc quan `409 MFO_DRAFT_CONFLICT` | `BFA/MFO/MFO-amendment-khai-ho-2026-10-04.docx` |
| AMENDMENT-A1..A1.5 BE MFO Full-Set | v1.2.0 | — | Hợp đồng BE Full-Set, ngữ nghĩa cạnh đồ thị (liên quan gián tiếp) | `BFA/MFO/AMENDMENT-A1*` |

Thứ tự thời gian đáng lưu ý: MFO-DOCTRINE-3.0 (13/10) tuyên bố là "chuẩn duy nhất", nhưng các đặc tả Unified 5L (29/11) và E2E V2.3 (05/12) ra đời sau và dùng bộ trạng thái khác. Xem Gap G-12.

## 4. Amendment RP/OP cũ và Tenant / Governance

| Mã | Phiên bản / Trạng thái | Liên quan NOMP | Đường dẫn |
| :--- | :--- | :--- | :--- |
| AMEND-RP-OP-2026-03-BASELINE | 7.1 — "FROZEN / READY FOR IMPLEMENTATION", 18/11/2026 | Baseline RP/OP cũ: ARCH-03 cấm `ONBOARDING_APPROVE` tự động tạo/gợi ý `parentages` hoặc `branches`; Sandbox tenant 30 ngày + đệm 30 ngày; `409 CONCURRENT_TRANSACTION_LOCKED` | `Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-03-BASELINE.md` |
| AMEND-RP-OP-2026-02 — Multi-Home Context Isolation | V1.2, "Draft — chờ đóng băng" | Đổi `activeTenantId` không rò dữ liệu (fail-closed); ALS cho job nền | `Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-02-Multi-Home Context Isolation.md` |
| AMEND-RP-OP-2026-03-FTDI-ALIGNMENT | V2.0.0 - DRAFT / IMPLEMENTING | FE RP/OP tích hợp FTDI & Multi-Home | `Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-03-FTDI-ALIGNMENT.md` |
| AMEND-RP-OP-2026-01-V1.1 | 09/11/2026 | "RP&OP độc lập với MFO. MFO chạy sau khi OP kết thúc." | `Doctrines docs/Onboarding/New RP&OP/AMEND-RP-OP-2026-01-V1.1.md` |
| ARCH-SPEC-RBAC-REBAC-2026 | V1.3.0-SSOT-UNIFIED-FINAL, APPROVED | Phân quyền 4 tầng; "Không ghi sổ lô `UN_EP` khi `resolvedAnchorMemberId == NULL`" | `BFA/Schema Evolution/ARCH-SPEC-RBAC-REBAC-2026-V1.3.md` |

## 5. Thứ tự ưu tiên khi các amendment xung đột

Không tài liệu nào trong repo định nghĩa quy tắc ưu tiên chung giữa amendment NOP, amendment MFO và amendment cửa hứng khi chúng mâu thuẫn (ví dụ G-01, G-03). NOMP chỉ liệt kê xung đột; việc quyết định baseline hiệu lực thuộc thẩm quyền của người phê chuẩn. Xem Gap G-24.

# 06 — Gap và điểm chưa liền mạch phát hiện từ tài liệu

[← 05](./05-FROZEN-AMENDMENTS-REGISTRY.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [Chỉ mục](./README.md) · [07 →](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md)

Đây là đầu vào trực tiếp cho **Bước 2 (Review code BE & FE)**. NOMP **không** chọn phương án giải quyết cho các xung đột; mỗi gap chỉ ghi nhận bằng chứng từ nguồn và điểm cần kiểm tra trong code.

Mức độ:
- **Cao**: có thể làm sai luồng nghiệp vụ hoặc vi phạm Fail-Closed / ghi sổ sai.
- **Trung bình**: gây hiểu sai khi triển khai hoặc kiểm thử, cần chốt baseline.
- **Thấp**: vấn đề thuật ngữ, trạng thái tài liệu, tính đầy đủ của tài liệu.

## 0. Quyết định Baseline đã chốt (Hybrid — Baseline cho Bước 2)

Người phê chuẩn chọn phương án **Hybrid** và chốt 4 quyết định chuẩn hóa dưới đây (ngày 2026-12-29) làm **Baseline chính thức cho Bước 2 (Review code BE & FE)**:

| Mã Gap | Trạng thái | Quyết định đã chốt (Baseline Bước 2) |
| :--- | :---: | :--- |
| **G-01** | **Đã quyết định** | Giữ chuẩn `ANC-2 = SPOUSE_ANCHOR`, `ANC-3 = PARENT_ANCHOR` (theo `NOP-BPA-001`, `NOP-IP-001`, Handoff V1.2; bác bỏ đảo nhãn ở `NOP-AMEND-002` DELTA-06). |
| **G-02** | **Đã quyết định** | Khi hạ cấp `DOWNGRADE_TO_ANC0`, bắt buộc ghi đè **cả `anchor_level` lẫn `anchor_type`** về `'ANC-0'`. |
| **G-03** | **Đã quyết định** | Áp dụng ngoại lệ `UNANCHORED_5L` (`ANC-0`): **không bắt buộc `resolvedAnchorMemberId` tại Cửa 2** (các lô `UNANCHORED` khác vẫn Fail-Closed bắt buộc điểm neo). |
| **G-12** | **Đã quyết định** | Dùng **6 trạng thái** (`DRAFT`, `PENDING`, `UNDER_REVIEW`, `NEEDS_REVISION`, `APPROVED`, `REJECTED`) + **3 cờ** (`plan_ok`, `result_submitted`, `result_ok`) làm chuẩn đối chiếu chính cho MFO. |

## 1. Bảng tổng hợp

| ID | Mức | Chủ đề | Tóm tắt |
| :--- | :---: | :--- | :--- |
| G-01 | Cao *(Đã quyết định)* | Nhãn ANC-2 / ANC-3 | **Đã quyết định:** Giữ chuẩn `ANC-2 = SPOUSE_ANCHOR`, `ANC-3 = PARENT_ANCHOR` (bác bỏ đảo nhãn DELTA-06) |
| G-02 | Cao *(Đã quyết định)* | Hạ cấp về ANC-0 | **Đã quyết định:** `DOWNGRADE_TO_ANC0` bắt buộc ghi đè cả `anchor_level` lẫn `anchor_type` về `'ANC-0'` |
| G-03 | Cao *(Đã quyết định)* | Neo ở Cửa 2 cho ANC-0 | **Đã quyết định:** Ngoại lệ `UNANCHORED_5L` (`ANC-0`) không bắt buộc `resolvedAnchorMemberId` tại Cửa 2 |
| G-04 | Cao | Mô hình cụm chưa neo | Ít nhất 5 cách lưu cụm chưa neo khác nhau trong tài liệu |
| G-05 | Cao | Điều kiện lên Cửa 2 của cụm dự bị | `provisional_trees` cần `resolved_anchor_member_id` để `READY_FOR_GATE2`; cụm nổi ANC-0 của handoff không cần neo |
| G-06 | Cao | `granted_generation` cho ANC-0 | Handoff bắt NOP cấp `granted_generation`; không tài liệu NOP nào định nghĩa trường này |
| G-07 | Cao | `UNANCHORED_GRANT` | INV-02 bắt grant cho `lot_mode = UNANCHORED`; NOP ANC-0 không có grant |
| G-08 | Trung bình | Hạt giống đầu vào | `rap_seed` (RP/OP) và `MFO_BOOTSTRAP_SEED` (NOP) cùng tồn tại trong đặc tả MFO |
| G-09 | Trung bình | Seed mode | 5 Seed Context / seed mode của MFO chưa được ánh xạ đầy đủ với 6 ANC |
| G-10 | Trung bình | Trạng thái `members` | `DU_BI` sau NOP APPROVE, `CHINH_THUC` sau Cửa 2, root ANC-0 `CHINH_THUC` |
| G-11 | Trung bình | Gate 1 của CLAN_SETUP | BPMN 1.7 "Qua 2 cửa"; handoff và E2E V2.1 "auto-pass Gate 1" |
| G-12 | Trung bình *(Đã quyết định)* | Máy trạng thái MFO | **Đã quyết định:** Dùng 6 trạng thái + 3 cờ (`plan_ok`, `result_submitted`, `result_ok`) làm chuẩn đối chiếu chính |
| G-13 | Thấp | Trùng mã amendment | `AMEND-MFO-2026-02` dùng cho cả ENTITY-RESOLUTION và NOP-HANDOFF-GATE |
| G-14 | Thấp | Trạng thái ESAP | Chuỗi trạng thái `FINAL-FROZENDRAFT` không rõ là Frozen hay Draft |
| G-15 | Trung bình | `anchorRelationType`, `requireAnchorAtGate2` | Handoff không có bảng giá trị theo từng ANC |
| G-16 | Trung bình | Thứ tự đọc điểm neo | Các mục trong handoff nêu thứ tự đọc khác độ dài; Mục 4 chỉ `anchor_level ?? anchor_type` |
| G-17 | Trung bình | SPF "12 trường" | Danh sách 12 trường của DA-001 khác danh sách của ESAP |
| G-18 | Thấp | "Sandbox" | NOP "DRAFT (Sandbox)" và RP/OP "Sandbox tenant 30 ngày" là hai khái niệm khác nhau |
| G-19 | Trung bình | Khóa idempotency | Handoff dùng `op_case_id` (tên của OP cũ), không chỉ rõ trường của hồ sơ NOP |
| G-20 | Thấp | NP&OP hay RP/OP | Repo chỉ dùng RP/OP; không có câu "thay thế sau UAT" |
| G-21 | Trung bình | Tenant isolation S0.1 | Đặc tả NOP, MFO, handoff không nhắc Tenant Context / S0.1 |
| G-22 | Thấp | NOP-HANDOVER-001 | Tiêu đề "12 CHỐT" nhưng chỉ liệt kê 8 mục |
| G-23 | Thấp | Trạng thái handoff | "STATUS: Frozen" nhưng Mục 9 ghi "Freeze amendment sau khi UAT" |
| G-24 | Trung bình | Ưu tiên amendment | Không có quy tắc ưu tiên khi amendment NOP, MFO, handoff mâu thuẫn |
| G-25 | Trung bình | Gợi ý quan hệ sau APPROVE | RP/OP baseline cấm `ONBOARDING_APPROVE` tự tạo/gợi ý `parentages`; NOP BPA nói MFO gợi ý nối quan hệ |
| G-26 | Thấp | `is_clan` | Amendment 4: hệ thống gán; Amendment 5 và Doctrine 3.0: ghi theo giá trị đã chọn |
| G-27 | Thấp | Multi-home | MFO Doctrine v1.3 "Multi-home = không làm"; NOP có CTX-04 MULTI_HOME_JOIN |
| G-28 | Trung bình | Bản sao cũ | `Doctrines docs/MFO/` giữ bản cũ của ENTITY-RESOLUTION (2.0) và SCORING (2.0) |
| G-29 | Trung bình | Fallback mặc định ANC-0 | Handoff ghi nhận `nopHandoff.service.js` dùng `spaf.anchor_type` mặc định `'ANC-0'`, trái với cấm fallback âm thầm |

## 2. Chi tiết

### G-01 — Đảo nhãn ANC-2 / ANC-3 (Cao — Đã quyết định)

> **Trạng thái: Đã quyết định (Baseline Bước 2).** Giữ chuẩn **`ANC-2 = SPOUSE_ANCHOR`**, **`ANC-3 = PARENT_ANCHOR`** (bác bỏ đảo nhãn trong `NOP-AMEND-002` DELTA-06). Bước 2 đối chiếu và chỉnh code FE/BE NOP nếu còn lệch theo DELTA-06.

- `NOP-BPA-001` v3.1.0 Mục 2: ANC-2 = SPOUSE_ANCHOR (Vợ/Chồng); ANC-3 = PARENT_ANCHOR (Cha/Mẹ).
- `NOP-IP-001` UAT-05: "ANC-2 (Vợ/Chồng đã khuất) & ANC-3 (Cha đã khuất)".
- Handoff V1.2 Mục 5 và alias Mục 6.5: `SPOUSE_ANCHOR` → ANC-2; `PARENT_ANCHOR` → ANC-3.
- **`NOP-AMEND-002` v3.1.4 DELTA-06**: "ANC-2 (PARENT_ANCHOR): Nối dưới Cha (CHA) hoặc Mẹ (ME)"; "ANC-3 (SPOUSE_ANCHOR): Nối qua Vợ hoặc Chồng (VO_CHONG)". AC-AMEND-06 cũng ghi "ANC-2 (Nối dưới Cha hoặc Mẹ)".
- Hệ quả: nếu FE/BE NOP theo AMEND-002, một hồ sơ nối qua vợ/chồng có thể mang mã ANC-3 và bị cửa hứng map thành `PARENT_ANCHOR`.
- **Bước 2:** kiểm tra mã ANC mà FE `/onboarding/nop` gửi cho từng vai trò, và mã mà `nopHandoff.service.js` / `resolveMfoFlowFromNop` nhận.

### G-02 — Hạ cấp về ANC-0 có thể bị bỏ qua (Cao — Đã quyết định)

> **Trạng thái: Đã quyết định (Baseline Bước 2).** Khi Admin thực hiện hạ cấp `DOWNGRADE_TO_ANC0`, hệ thống **bắt buộc ghi đè cả `anchor_level` lẫn `anchor_type`** về `'ANC-0'`. Bước 2 kiểm tra và vá nếu code mới chỉ đổi `anchor_type`.

- NOP-AMEND-002 Mục 3.2: khi Admin hạ cấp, "`anchor_type` được hạ cấp từ ANC-2/3/4 về `'ANC-0'`", `anchor_resolution_status = 'DOWNGRADED_TO_ANC0'`, `approvedAnchorMemberId = null`. Không nói `anchor_level` có đổi hay không.
- Handoff V1.2 Mục 6.5 đọc `anchor_level` trước `anchor_type`.
- Hệ quả: nếu `anchor_spec.anchor_level` vẫn là ANC-2/3/4, cửa hứng sẽ kích hoạt flow đã neo dù Admin đã hạ cấp.
- **Bước 2:** kiểm tra khi `DOWNGRADE_TO_ANC0`, những trường nào được ghi lại; kiểm tra cửa hứng có xét `anchor_resolution_status` không.

### G-03 — Yêu cầu điểm neo ở Cửa 2 cho lô UNANCHORED (Cao — Đã quyết định)

> **Trạng thái: Đã quyết định (Baseline Bước 2).** Áp dụng ngoại lệ **`UNANCHORED_5L` (`ANC-0`) không bắt buộc `resolvedAnchorMemberId` tại Cửa 2** (Root Line 0 ghi sổ độc lập, `father_id/mother_id = null`, `generation = granted_generation`). Các lô `UNANCHORED` khác vẫn Fail-Closed bắt buộc điểm neo. Bước 2 kiểm tra toàn bộ BE (`mfo.gate2.js`, `mfoResultProcess.definition.js`, `mfo.service.js`) và FE Cửa 2 theo chuẩn này.

- RBAC V1.3: "Không ghi sổ lô `UN_EP` khi `resolvedAnchorMemberId == NULL`".
- Handoff V1.2 Mục 2 ghi nhận hiện trạng: "`mfo.gate2.js` | UNANCHORED bắt buộc `resolvedAnchorMemberId` | Lệch với thiết kế ANC-0 (cụm độc lập)".
- Handoff V1.2 Mục 6.2: nhánh `UNANCHORED` + `mfo_flow_id === 'UNANCHORED_5L'` **không** bắt `resolvedAnchorMemberId`; Mục 7: "Pure ANC-0 sau Gate 2 là cụm nổi (floating cluster) hợp lệ".
- **Bước 2:** kiểm tra `mfo.gate2.js` và UI Cửa 2 có ngoại lệ theo `mfo_flow_id` đã lưu hay không; kiểm tra RBAC V1.3 có được amendment nào điều chỉnh không.

### G-04 / G-05 — Nhiều mô hình cụm chưa neo (Cao)

| Mô hình | Lưu trữ | Điều kiện lên Cửa 2 / ghép | Nguồn |
| :--- | :--- | :--- | :--- |
| Cây nhỏ Path B | `small_trees` `CHO_GHEP` | Admin ghép | CANVAS-LINK 5.4 |
| Single 5L | `proposals` `lot_mode = UNANCHORED`; `small_trees` DEPRECATED | Cửa 2 chốt `resolvedAnchorMemberId` | Unified 5L V3.2 |
| Provisional branch | `branches.status = PROVISIONAL` | Admin ghép → `MERGED` | FTDI 1.0.5; RBAC V1.3 |
| Kho Cụm Dự bị | `provisional_trees` | `resolved_anchor_member_id != NULL` → `READY_FOR_GATE2` | E2E SPEC V2.3 |
| Cụm nổi ANC-0 | Sau Gate 2, root `CHINH_THUC` | Không cần neo; CLAN_ADMIN gắn sau bằng ANC-3/ANC-4 | handoff V1.2 |

- Handoff Mục 3 đặt "Thay đổi logic bên trong provisional-tree" ngoài phạm vi.
- **Bước 2:** xác định API `GET /api/provisional-trees` và luồng ANC-0 thực tế dùng mô hình nào; kiểm tra điều kiện `READY_FOR_GATE2`.

### G-06 — `granted_generation` cho ANC-0 (Cao)

- Handoff V1.2 Mục 6.8: "Nếu flow là `UNANCHORED_5L` mà NOP chưa cấp `granted_generation`: cửa hứng từ chối với lỗi `GRANTED_GENERATION_REQUIRED`".
- `NOP-BPA-001`, `NOP-DA-001`, các amendment NOP không nhắc `granted_generation`.
- MFO: "Duyệt khung: Admin chốt đời tuyệt đối Origin (`granted_generation`)" (`BFA-MFO-Doctrine-v1.3.0`); Amendment 4: "Admin xác nhận số hệ thống đọc ra, không nhập số khác".
- Script `patch_admin_mfo_flow_policy.sh` đặt `requiresGenConfirm = isUnanchored5LFlow || persistedMfoFlowId === 'CLAN_SETUP' || selectedGate === 'PLAN'`.
- **Bước 2:** xác định nơi `granted_generation` của ANC-0 được cấp (NOP APPROVE, cửa hứng, hay Cửa 1) và hành vi khi thiếu.

### G-07 — `UNANCHORED_GRANT` (Cao)

- Unified 5L V3.2 INV-02: khi `lot_mode === 'UNANCHORED'` (không phải `CLAN_SETUP`), bắt buộc `unanchored_grant.enabled === true` và còn hạn; nếu không `403 UNANCHORED_GRANT_REQUIRED`.
- E2E SPEC V2.1: UN-EP "yêu cầu có `UNANCHORED_GRANT`"; `rap_seed` "tự động cấp quyền gợi ý (Pre-checked Grant)".
- NOP: ANC-0 là khai báo của Guest, bắt buộc Người giới thiệu; không tài liệu NOP nào nhắc `UNANCHORED_GRANT`.
- **Bước 2:** kiểm tra lô `UNANCHORED_5L` sinh từ NOP có bị INV-02 chặn không, và ai cấp grant.

### G-08 — `rap_seed` và `MFO_BOOTSTRAP_SEED` (Trung bình)

- E2E SPEC V2.1/V2.3 mô tả đầu vào MFO là `onboarding_cases.metadata.rap_seed` sau duyệt RP/OP, tiêu thụ một lần.
- NOP DA-001: khi APPROVE lưu `MFO_BOOTSTRAP_SEED` chứa `prefilled_family_spf`.
- **Bước 2:** kiểm tra MFO đọc seed nào cho hồ sơ NOP, và `rap_seed` còn được dùng không.

### G-09 — Seed mode (Trung bình)

- Handoff Mục 6.3: "Seed mode phản ánh đúng flow đã resolve (UN_EP cho ANC-0, EP_LOCKED cho các cấp đã neo, CLAN_SETUP cho ROOT)".
- Handoff Mục 2: `mfo.seed.js` có UN_EP / EP_LOCKED / CLAN_SETUP / MANUAL.
- E2E SPEC V2.3 có 5 Seed Context: `NEW_EU_EP_LOCKED`, `NEW_EU_UN_EP`, `EEU_ANCHORED`, `ANCHORED_SUBTREE`, `MULTI_CLUSTER_UN_EP`.
- Không có bảng ánh xạ ANC-1..4 sang các Seed Context này (ví dụ ANC-1 SELF_CLAIM có tạo lô 5L không).
- **Bước 2:** đối chiếu seed mode thực tế theo từng ANC.

### G-10 — Trạng thái `members` (Trung bình)

- DA-001 và ESAP: khi duyệt NOP, `members` = `DU_BI` cho ANC-0/2/3/4, `CHINH_THUC` cho ANC-1/CLAN_SETUP.
- MFO-DOCTRINE-3.0: khi duyệt tờ khai, `members.status = CHINH_THUC`.
- Handoff 6.2: root Line 0 của ANC-0 sau Gate 2 có `status = CHINH_THUC`.
- Chưa có tài liệu mô tả thời điểm chuyển `DU_BI` → `CHINH_THUC` cho các thành viên khác trong cụm ANC-0/2/3/4.
- **Bước 2:** kiểm tra trạng thái `members` tại từng mốc.

### G-11 — Gate 1 của CLAN_SETUP (Trung bình)

- BPMN 1.7: `NEW_CLAN_SETUP` "Qua 2 cửa (Cửa 1 chốt khung → Cửa 2 chốt hồ sơ & ghi thẳng Cây Chính)".
- Handoff V1.2 Mục 5: "auto-pass Gate 1 nếu đủ điều kiện".
- E2E SPEC V2.1: "Auto-Pass Gate 1 ... dành riêng cho luồng `Clan-Setup`".
- **Bước 2:** kiểm tra ANC-ROOT có qua Cửa 1 không.

### G-12 — Máy trạng thái MFO (Trung bình — Đã quyết định)

> **Trạng thái: Đã quyết định (Baseline Bước 2).** Dùng **6 trạng thái** (`DRAFT`, `PENDING`, `UNDER_REVIEW`, `NEEDS_REVISION`, `APPROVED`, `REJECTED`) + **3 cờ** (`plan_ok`, `result_submitted`, `result_ok`) làm chuẩn đối chiếu chính cho MFO. Bước 2 đối chiếu `schema.prisma`, SRPF definitions và API/FE với chuẩn 6 trạng thái + 3 cờ này.

- MFO-DOCTRINE-3.0 (13/10/2026): "Chỉ có sáu trạng thái: DRAFT, PENDING, UNDER_REVIEW, NEEDS_REVISION, APPROVED, REJECTED" + cờ `plan_ok`, `result_submitted`, `result_ok`; tuyên bố thay thế Core 2.0 và Amendment 1–5.
- BPMN 1.7 / Unified 5L V3.2 (29/11/2026): DRAFT, SUBMITTED_PLAN, NEEDS_REVISION_PLAN, PLAN_APPROVED, SUBMITTED_RESULT, NEEDS_REVISION_RESULT, APPROVED, CANCELLED, REJECTED.
- `provisional_trees`: DRAFT, SUBMITTED_GATE1, VERIFIED_CLUSTER, READY_FOR_GATE2, MERGED, REJECTED.
- **Bước 2:** xác định bộ trạng thái trong `schema.prisma` và API.

### G-13 — Trùng mã `AMEND-MFO-2026-02` (Thấp)

`BFA/MFO/AMEND-MFO-2026-02-ENTITY-RESOLUTION-2.2-Final-Frozen.md` và `BFA/MFO/AMEND-MFO-2026-02-NOP-HANDOFF-GATE-Frozen.md` cùng mang mã `AMEND-MFO-2026-02`. Khi trích dẫn cần ghi đủ hậu tố.

### G-14 — Trạng thái ESAP (Thấp)

`AMEND-MFO-2026-04` ghi Status `FINAL-FROZENDRAFT`, trong khi tên file là `FINAL-FROZEN`.

### G-15 — `anchorRelationType` và `requireAnchorAtGate2` (Trung bình)

- Handoff 6.1: hàm trả `{ mfo_flow_id, lotMode, anchorRelationType, requireAnchorAtGate2 }`.
- Bảng Mục 5 chỉ có `mfo_flow_id`, `lotMode`, hành vi. Chỉ ANC-0 có quy tắc rõ về việc không bắt neo.
- Enum `anchor_relation_type` của Unified 5L có 4 giá trị; ANC-4 (cầu nối qua ông/bà) không khớp trực tiếp giá trị nào.
- **Bước 2:** kiểm tra giá trị trả về thực tế cho từng ANC.

### G-16 — Thứ tự đọc điểm neo (Trung bình)

- Handoff Mục 4 (sơ đồ) và AC-11: `anchor_level ?? anchor_spec?.anchor_level ?? anchor_type`.
- Handoff Mục 6.5: thứ tự 6 nguồn, seed trước rồi spaf.
- **Bước 2:** kiểm tra thứ tự thực tế và trường hợp seed và spaf khác nhau.

### G-17 — SPF "12 trường" (Trung bình)

- DA-001: `person_ref_id`, `is_unknown`, `full_name`, `alias_name`, `gender`, `is_alive`, `birth_date_info`, `death_date_info`, `hometown_address`, `current_residence`, `contact`, `occupation`, `biography` (liệt kê 13 khóa, gọi là 12 trường).
- ESAP: `full_name`, `gender`, `is_alive`, `birth_date`, `death_date`, `is_clan`, `child_type`, `alias`, `origin_address`, `residence_address`, `contact`, `note`.
- **Bước 2:** kiểm tra ánh xạ tên trường khi prefill Cửa 2 từ SPAF.

### G-18 — "Sandbox" (Thấp)

NOP BPA: `user_member_links = DRAFT` (Sandbox). RP/OP baseline: Sandbox tenant 30 ngày + đệm 30 ngày cho CLAN_SETUP. Hai khái niệm khác nhau, cùng tên.

### G-19 — Khóa idempotency `op_case_id` (Trung bình)

Handoff 6.7 dùng `correlation_id` hoặc `op_case_id`. Không nói `op_case_id` tương ứng trường nào của hồ sơ NOP (`onboarding_cases.id`?). **Bước 2:** kiểm tra khóa chống trùng thực tế.

### G-20 — NP&OP hay RP/OP (Thấp)

Repo dùng "RP/OP" hoặc "RP&OP". `NOP-IP-001` Slice 5 chỉ nói gỡ dead-code RP/OP. FTDI 1.0.5 yêu cầu không phá vỡ RP/OP đã CLOSED. Không có tài liệu nói rõ thời điểm NOP thay thế RP/OP "sau UAT".

### G-21 — Tenant isolation S0.1 (Trung bình)

Quy tắc S0.1 nằm ở `HandOver-Post-OP-A01-2026-08-28` và Prisma Usage Doctrine. Các đặc tả NOP, MFO và handoff không nhắc. **Bước 2:** kiểm tra mọi API NOP/MFO (kể cả `GET /api/provisional-trees`) thiết lập ALS trước truy vấn STRICT.

### G-22 — NOP-HANDOVER-001 (Thấp)

Mục 2 có tiêu đề "12 CHỐT KIẾN TRÚC BẮT BUỘC TUÂN THỦ KHI VIẾT CODE" nhưng chỉ đánh số 1–8.

### G-23 — Trạng thái handoff (Thấp)

Đầu và cuối tài liệu ghi "STATUS: Frozen"; Mục 9 bước 8 ghi "Freeze amendment sau khi UAT".

### G-24 — Ưu tiên giữa các amendment (Trung bình)

Không có quy tắc ưu tiên chung trong tài liệu gốc. Trong đó **G-01, G-02, G-03, G-12 đã được chốt Baseline (Hybrid)**; các xung đột còn lại như G-11 vẫn cần xác nhận ở Bước 2.

### G-25 — Gợi ý quan hệ sau APPROVE (Trung bình)

- `AMEND-RP-OP-2026-03-BASELINE` ARCH-03: "`ONBOARDING_APPROVE` **cấm tuyệt đối mọi logic tự động tạo/gợi ý `parentages` hoặc `branches`**".
- `NOP-BPA-001`: sau APPROVE, "MFO gợi ý nối quan hệ hôn nhân" (ANC-2), "MFO gợi ý nối quan hệ huyết thống" (ANC-3).
- Nếu quy tắc ARCH-03 vẫn áp dụng cho NOP APPROVE thì cần làm rõ "gợi ý" xảy ra ở MFO chứ không ở bước APPROVE.

### G-26 — `is_clan` (Thấp)

Amendment 4: `is_clan` do "Hệ thống" gán, "EU không chọn". Amendment 5: "Giá trị đã chọn được giữ trong hồ sơ tờ khai. Khi admin duyệt, giá trị đó được ghi vào members.is_clan." Doctrine 3.0: "ghi members.status = CHINH_THUC và members.is_clan bằng câu đã chọn". ESAP: `is_clan` bắt buộc.

### G-27 — Multi-home (Thấp)

`BFA-MFO-Doctrine-v1.3.0`: "Multi-home = không làm". NOP DA-001 có `CTX-04` `MULTI_HOME_JOIN`; UAT-06 kiểm thử Multi-Home.

### G-28 — Bản sao cũ (Thấp → Trung bình)

`Doctrines docs/MFO/` có ENTITY-RESOLUTION 2.0 và SCORING 2.0; `BFA/MFO/` có 2.2 và 2.1. Cần dùng bản trong `BFA/MFO/` trừ khi có chỉ định khác.

### G-29 — Fallback mặc định ANC-0 (Trung bình)

Handoff Mục 2: "`nopHandoff.service.js` (thực tế) | Dùng trường phẳng `spaf.anchor_type` (mặc định `'ANC-0'`)". Mục 6.5: "Tuyệt đối không fallback âm thầm sang `UNANCHORED_5L` hoặc `ANCHORED`". **Bước 2:** kiểm tra giá trị mặc định `'ANC-0'` đã được bỏ chưa.

## 3. Liên kết tới đối chiếu tuân thủ SRPF

Kết quả đối chiếu tài liệu NOP và MFO với SRPF nằm tại [07 Mục 6](./07-DETAILED-BPM-AND-UI-DATA-REQUIREMENTS.md): NOP không trích dẫn SRPF; MFO chỉ trích dẫn trong một số tài liệu (Core Lifecycle 2.0, Core Amendment 1, PLAN V3.0). Cả hai đều có vòng trả lại / nộp lại nhưng chưa quy định đầy đủ Correlation theo từng Action, BPL và Communication Ledger. Bước 2 kiểm tra thêm `SRPF-01`..`SRPF-10`, liên quan tới G-04, G-05, G-11, G-12, G-14, G-19, G-20, G-21, G-24, G-27 và L-01..L-11. Danh sách G-01..G-29 giữ nguyên mã.

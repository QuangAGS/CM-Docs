# 03 — Các cấp điểm neo ANC-0..4 + ANC-ROOT và ánh xạ sang flow MFO

[← 02](./02-END-TO-END-BUSINESS-PROCESS.md) · [NOMP-MASTER](./NOMP-MASTER.md) · [04 →](./04-GOVERNANCE-INVARIANTS.md)

## 1. Bảng điểm neo theo NOP-BPA-001 v3.1.0 (Mục 2)

| Cấp điểm neo | Ý nghĩa & quan hệ dòng họ | Trạng thái sau APPROVE | Hành động tiếp theo tại MFO |
| :--- | :--- | :--- | :--- |
| ANC-0 (UNANCHORED_5L) | Chưa tìm thấy người thân trên cây (Bắt buộc Referrer) | `user_member_links = DRAFT` (Sandbox); `approved_ep_member_id = null` | Dựng cụm gia đình độc lập tối đa 5 đời bằng `MFO_BOOTSTRAP_SEED` |
| ANC-1 (SELF_ANCHOR) | Tự nhận hồ sơ của chính mình có sẵn trên cây (CTX-02) | `user_member_links = DA_DUYET`; `approved_ep_member_id = target_member_id` | Vào thẳng cây chính thức (kèm tờ trình `PROFILE_CORRECTION` nếu có Diff cấu trúc) |
| ANC-2 (SPOUSE_ANCHOR) | Nối qua Vợ hoặc Chồng đã có trên cây (Bên Vợ/Chồng) | `user_member_links = DRAFT`; `approved_ep_member_id = spouse_member_id` | MFO gợi ý nối quan hệ hôn nhân (`marriages`) với `spouse_member_id` |
| ANC-3 (PARENT_ANCHOR) | Nối dưới Cha hoặc Mẹ đã có trên cây (Bên Nội / Ngoại) | `user_member_links = DRAFT`; `approved_ep_member_id = parent_member_id` | MFO gợi ý nối quan hệ huyết thống dưới `parent_member_id` |
| ANC-4 (ANCESTOR_ANCHOR) | Nối qua Ông hoặc Bà đời trên đã có trên cây | `user_member_links = DRAFT`; `approved_ep_member_id = ancestor_member_id` | MFO dùng SPF Cha/Mẹ trong seed làm nút cầu nối trung gian |

**ANC-ROOT**: `NOP-DA-001` khai báo `anchor_level: 'ANC-0' | 'ANC-1' | 'ANC-2' | 'ANC-3' | 'ANC-4' | 'ANC-ROOT'`. Báo cáo kiểm toán NOP gắn "INV-NOP-05 (CTX-05 / ANC-ROOT)" và "CTX-05 (CLAN_SETUP + ROOT_INIT / ANC-ROOT)". `NOP-BPA-001` không có dòng ANC-ROOT trong bảng điểm neo.

## 2. Bảng ánh xạ chính thức của cửa hứng (handoff V1.2 Mục 5)

| ANC (từ NOP) | `mfo_flow_id` | `lotMode` | Hành vi chính sau Cửa 2 |
| :--- | :--- | :--- | :--- |
| ANC-0 (UNANCHORED_5L) | `UNANCHORED_5L` | UNANCHORED | Tạo cụm độc lập, root không cha/mẹ, generation theo `granted_generation`, không bắt neo |
| ANC-1 (SELF_ANCHOR) | `SELF_CLAIM` | ANCHORED | Gắn vào member có sẵn (SAME_PERSON), không tạo member mới thừa |
| ANC-2 (SPOUSE_ANCHOR) | `SPOUSE_ANCHOR` | ANCHORED | Tạo / gợi ý marriage với điểm neo |
| ANC-3 (PARENT_ANCHOR) | `PARENT_ANCHOR` | ANCHORED | Gắn parentage dưới điểm neo (AS_CHILD_OF_ANCHOR) |
| ANC-4 (ANCESTOR_ANCHOR) | `ANCESTOR_BRIDGE` | ANCHORED | Dùng SPF cha/mẹ làm nút cầu nối trung gian |
| ANC-ROOT / CLAN_SETUP | `CLAN_SETUP` | CLAN_SETUP | Khởi tạo dòng họ mới, auto-pass Gate 1 nếu đủ điều kiện |

## 3. Alias được chấp nhận (handoff V1.2 Mục 6.1, 6.5)

| Alias | ANC chuẩn |
| :--- | :--- |
| `UNANCHORED_5L` | ANC-0 |
| `SELF_ANCHOR` | ANC-1 |
| `SPOUSE_ANCHOR` | ANC-2 |
| `PARENT_ANCHOR` | ANC-3 |
| `ANCESTOR_ANCHOR` | ANC-4 |
| `CLAN_SETUP` | ANC-ROOT |

## 4. Ma trận tổng hợp ANC × CTX × flow × dữ liệu

| ANC | Alias | CTX thường gặp (theo nguồn) | `mfo_flow_id` | `lotMode` | `members` khi NOP APPROVE (DA-001) | `user_member_links` sau APPROVE (BPA-001) | `requireAnchorAtGate2` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ANC-0 | UNANCHORED_5L | CTX-01 (UAT-03) | `UNANCHORED_5L` | UNANCHORED | `DU_BI` | DRAFT, EP = null | **Không** bắt `resolvedAnchorMemberId` (handoff 6.2). Giá trị boolean cụ thể không được liệt kê trong nguồn |
| ANC-1 | SELF_ANCHOR | CTX-02 (UAT-04) | `SELF_CLAIM` | ANCHORED | giữ `CHINH_THUC` | DA_DUYET, EP = target | Không nêu riêng; "Các flow khác giữ logic anchor hiện có" |
| ANC-2 | SPOUSE_ANCHOR | CTX-01 (UAT-05) | `SPOUSE_ANCHOR` | ANCHORED | `DU_BI` | DRAFT, EP = spouse | Như trên |
| ANC-3 | PARENT_ANCHOR | CTX-01 (UAT-05) | `PARENT_ANCHOR` | ANCHORED | `DU_BI` | DRAFT, EP = parent | Như trên |
| ANC-4 | ANCESTOR_ANCHOR | — | `ANCESTOR_BRIDGE` | ANCHORED | `DU_BI` | DRAFT, EP = ancestor | Như trên |
| ANC-ROOT | CLAN_SETUP | CTX-05 (UAT-07) | `CLAN_SETUP` | CLAN_SETUP | giữ `CHINH_THUC` | DA_DUYET | Không nêu |

Hàm `resolveMfoFlowFromNop` trả về `{ mfo_flow_id, lotMode, anchorRelationType, requireAnchorAtGate2 }` (handoff 6.1). Tài liệu **không** có bảng giá trị `anchorRelationType` và `requireAnchorAtGate2` theo từng ANC; chỉ có mô tả hành vi ở Mục 5 và quy tắc 6.2 cho ANC-0. Xem Gap G-15.

## 5. `anchorRelationType` trong MFO (Unified 5L V3.2 Mục 0)

Enum 4 kiểu quan hệ khi Cửa 2 gắn `Line 0` của lô `UNANCHORED` vào `resolved_anchor_member_id`:

| Giá trị | Nghĩa |
| :--- | :--- |
| `AS_CHILD_OF_ANCHOR` | `Line 0` là con của điểm neo |
| `AS_SPOUSE_OF_ANCHOR` | `Line 0` là vợ/chồng của điểm neo |
| `AS_SIBLING_OF_ANCHOR` | `Line 0` là anh/chị/em cùng cha/mẹ với điểm neo |
| `SAME_PERSON_AS_ANCHOR` | `Line 0` trùng chính người đó (kích hoạt Entity Resolution nếu sai khác thuộc tính) |

Handoff V1.2 Mục 5 dùng các nhãn "SAME_PERSON" (ANC-1) và "AS_CHILD_OF_ANCHOR" (ANC-3) trong cột hành vi, nhưng không định nghĩa ánh xạ chính thức ANC → `anchorRelationType`.

## 6. `lot_mode` và chế độ khởi tạo MFO

### 6.1. `lot_mode` (Unified 5L V3.2)

| `lot_mode` | Định nghĩa |
| :--- | :--- |
| `ANCHORED` | Mặc định, bắt buộc `origin_member_id != NULL` trỏ tới một EM trên Cây Chính |
| `UNANCHORED` | `origin_member_id = NULL`, chỉ khởi tạo khi user có `UNANCHORED_GRANT` còn hiệu lực |
| `CLAN_SETUP` | Lô khởi tạo dòng họ mới của `CLAN_ADMIN` khi Cây Chính rỗng |

### 6.2. 5 Seed Context (E2E SPEC V2.3 Mục 3) — thiết kế cho đầu vào RP/OP

| Chế độ | Đối tượng | Gate Routing |
| :--- | :--- | :--- |
| `NEW_EU_EP_LOCKED` | New EU đã duyệt RP/OP với EP1/EP2 | Cửa 1 → Cửa 2 |
| `NEW_EU_UN_EP` | New EU duyệt RP/OP ở chế độ `UN_EP` (mặc định `quota = 1`) | Cửa 1 lưu `provisional_trees` (`VERIFIED_CLUSTER`); có EP mới lên Cửa 2 |
| `EEU_ANCHORED` | EEU đã có trên Cây Chính | Cửa 1 → Cửa 2 |
| `ANCHORED_SUBTREE` | Trưởng chi hoặc MX có grant `SUBTREE_EXPAND` | Trưởng chi: Bypass Gate 1; MX: Cửa 1 → Cửa 2 |
| `MULTI_CLUSTER_UN_EP` | MX / Ban biên soạn có grant `UNANCHORED_5L` | Cửa 1 lưu kho; Cửa 2 khi chốt EP |

Không tài liệu nào ánh xạ 6 cấp ANC của NOP sang 5 Seed Context này. Xem Gap G-09.

## 7. Các trường SPAF liên quan điểm neo

### 7.1. `anchor_spec` (NOP-DA-001 Mục 1)

```ts
anchor_spec: {
  anchor_level: 'ANC-0' | 'ANC-1' | 'ANC-2' | 'ANC-3' | 'ANC-4' | 'ANC-ROOT';
  anchor_type: string;
  anchor_member_id: string | null;
};
```

### 7.2. Bổ sung bởi NOP-AMEND-002 v3.1.4 (DELTA-07)

- `declared_anchor_role`: `'CHA' | 'ME' | 'VO_CHONG' | 'ONG' | 'BA' | null`.
- `anchor_resolution_status`: `'PENDING_ADMIN_VERIFY' | 'CONFIRMED_ANCHOR' | 'DOWNGRADED_TO_ANC0'`.
- Người thân làm điểm neo bắt buộc đủ 06 nhóm trường: (1) Họ tên, (2) Tình trạng sống/chết, (3) Nội tộc/Ngoại tộc, (4) Thân phận con, (5) Quê quán, (6) Ghi chú (`note`).

### 7.3. Hạ cấp về ANC-0 (NOP-AMEND-002 DELTA-09, Mục 3.2)

Khi Admin chọn "Không xác định điểm neo → Chuyển về cụm độc lập (ANC-0)": "`anchor_type` được hạ cấp từ ANC-2/3/4 về `'ANC-0'`", `anchor_resolution_status = 'DOWNGRADED_TO_ANC0'`, `approvedAnchorMemberId = null`. Vì cửa hứng đọc `anchor_level` **trước** `anchor_type`, xem Gap G-02. **Quyết định Baseline đã chốt (G-02):** `DOWNGRADE_TO_ANC0` bắt buộc ghi đè **cả `anchor_level` lẫn `anchor_type`** về `'ANC-0'`.

### 7.4. SPF 12 trường — hai danh sách khác nhau

| Nguồn | Danh sách |
| :--- | :--- |
| `NOP-DA-001` Mục 1 (`StandardPersonForm`) | `person_ref_id`, `is_unknown`, `full_name`, `alias_name`, `gender`, `is_alive`, `birth_date_info`, `death_date_info`, `hometown_address`, `current_residence`, `contact`, `occupation`, `biography` |
| `AMEND-MFO-2026-04` Mục 1 ("12 trường SPF lõi") | `full_name`, `gender`, `is_alive`, `birth_date`, `death_date`, `is_clan`, `child_type`, `alias`, `origin_address`, `residence_address`, `contact`, `note` |

Xem Gap G-17.

## 8. Root Line 0 và `granted_generation`

| Quy tắc | Nội dung | Nguồn |
| :--- | :--- | :--- |
| Root Line 0 của ANC-0 | `father_id`/`mother_id` = null, `generation` = `granted_generation`, `status` = `CHINH_THUC` | handoff V1.2 Mục 6.2, AC-2 |
| Bắt buộc `granted_generation` | Flow `UNANCHORED_5L` mà NOP chưa cấp `granted_generation` → `GRANTED_GENERATION_REQUIRED`; không mặc định `null` hoặc `1` | handoff V1.2 Mục 6.8, AC-10 |
| Ai chốt `granted_generation` trong MFO | "Duyệt khung: Admin chốt đời tuyệt đối Origin (`granted_generation`) và chi nếu có." | `BFA-MFO-Doctrine-v1.3.0` Mục 5 |
| Ý nghĩa trong SMP | "Đời 0 đã có trên sổ thì `granted_generation` phải bằng đời đó"; "Admin xác nhận số hệ thống đọc ra, không nhập số khác"; "Thiếu đời trên sổ thì không tạo" | `MFO-CORE-2.0-AMENDMENT4` Mục 6 |
| FE Cửa 2 | Script `patch_admin_mfo_flow_policy.sh` đặt `requiresGenConfirm = isUnanchored5LFlow || persistedMfoFlowId === 'CLAN_SETUP' || selectedGate === 'PLAN'` và chỉ bắt `hasValidGen && isGenConfirmed` khi `requiresGenConfirm` | `BFA/MFO/patch_admin_mfo_flow_policy.sh` |

Không tài liệu NOP nào (`NOP-BPA-001`, `NOP-DA-001`, các amendment NOP) nhắc tới `granted_generation`. Xem Gap G-06.

## 9. Xung đột nhãn ANC-2 / ANC-3

| Nguồn | ANC-2 | ANC-3 |
| :--- | :--- | :--- |
| `NOP-BPA-001` v3.1.0 Mục 2 | SPOUSE_ANCHOR (Vợ/Chồng) | PARENT_ANCHOR (Cha/Mẹ) |
| `NOP-IP-001` UAT-05 | ANC-2 (Vợ/Chồng đã khuất) | ANC-3 (Cha đã khuất) |
| Báo cáo kiểm toán NOP (Bảng 2) | Vợ/Chồng (ANC-2) | Cha/Mẹ (ANC-3) |
| handoff V1.2 Mục 5, alias 6.5 | ANC-2 (SPOUSE_ANCHOR) → `SPOUSE_ANCHOR` | ANC-3 (PARENT_ANCHOR) → `PARENT_ANCHOR` |
| **`NOP-AMEND-002` v3.1.4 DELTA-06** | **ANC-2 (PARENT_ANCHOR): Nối dưới Cha (CHA) hoặc Mẹ (ME)** | **ANC-3 (SPOUSE_ANCHOR): Nối qua Vợ hoặc Chồng (VO_CHONG)** |

**Quyết định Baseline đã chốt (G-01):** Giữ chuẩn **`ANC-2 = SPOUSE_ANCHOR`**, **`ANC-3 = PARENT_ANCHOR`** (bác bỏ đảo nhãn DELTA-06 trong `NOP-AMEND-002`). Xem chi tiết tại [06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md — G-01](./06-DOCUMENTED-GAPS-AND-DISCONTINUITIES.md).

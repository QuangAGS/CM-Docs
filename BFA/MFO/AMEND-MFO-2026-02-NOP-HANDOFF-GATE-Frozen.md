# AMEND-MFO-2026-02 — Cửa hứng NOP → MFO & Phân loại điểm neo rõ ràng

* PATH: BFA/MFO/AMEND-MFO-2026-02-NOP-HANDOFF-GATE.md
* DATETIME: 2026-12-26T23:17:00+07:00
* VERSION: V1.2 (bổ sung quy tắc đọc anchor_level ?? anchor_type)
* STATUS: Frozen
* SCOPE: Handoff từ NOP (SPAF / MFO_BOOTSTRAP_SEED) sang MFO 5L Pipeline
* THAM CHIẾU:
  - NOP-BPA-001 v3.1.0 FINAL FROZEN (ANC-0..4)
  - NOP-DA-001 v3.1.0 FINAL FROZEN (anchor_spec trong SPAF)
  - PLAN-MFO-2026-UNIFIED-E2E-SPEC
  - nopHandoff.service.js, mfo.seed.js, mfo.gate2.js hiện tại

---

## 1. Mục đích

Thiết lập một **cửa hứng (handoff gate)** rõ ràng giữa NOP và MFO.

Cửa hứng nhận kết quả đã phân loại của NOP (`anchor_level` / `anchor_type` trong SPAF + seed), ánh xạ thành flow MFO tương ứng, và kích hoạt đúng luồng xử lý. MFO không còn suy diễn lại loại điểm neo.

Mục tiêu:
- Tôn trọng frozen baseline của NOP.
- Phân loại 6 tình huống điểm neo thành điểm kích hoạt duy nhất cho các luồng MFO.
- Cho phép pure ANC-0 tồn tại độc lập sau Gate 2 (không bắt buộc neo ngay).
- Giữ nguyên dual-gate, audit, dual-write parentages của MFO phía sau cửa hứng.
- Áp dụng nguyên tắc Fail-Closed và Idempotency tại cửa hứng.

## 2. Vấn đề hiện tại

| Nguồn | Phân loại | Vấn đề |
|-------|-----------|--------|
| NOP (frozen) | ANC-0, ANC-1, ANC-2, ANC-3, ANC-4, ANC-ROOT | Rõ ràng, có hành động tiếp theo riêng |
| MFO code | `lotMode` (ANCHORED / UNANCHORED / CLAN_SETUP) + `anchorRelationType` | Phân loại rời, không map 1-1 |
| mfo.seed.js | UN_EP / EP_LOCKED / CLAN_SETUP / MANUAL | Chưa gắn chặt với ANC |
| mfo.gate2.js | UNANCHORED bắt buộc `resolvedAnchorMemberId` | Lệch với thiết kế ANC-0 (cụm độc lập) |
| nopHandoff.service.js (thực tế) | Dùng trường phẳng `spaf.anchor_type` (mặc định `'ANC-0'`) | Chưa đồng bộ hoàn toàn với cấu trúc `anchor_spec.anchor_level` của DA-001 |

Hệ quả: pipeline NOP → MFO dễ lệch baseline, pure ANC-0 không được xử lý đúng, khó kiểm thử và mở rộng.

## 3. Phạm vi

**Trong phạm vi:**
- Cửa hứng nhận kết quả NOP (SPAF `anchor_level` / `anchor_type` + MFO_BOOTSTRAP_SEED).
- Ánh xạ rõ ràng 6 cấp ANC → flow MFO.
- Điều chỉnh Gate 2 tôn trọng flow đã chọn (đặc biệt ANC-0).
- Fail-Closed, Idempotency, persistence của `mfo_flow_id`.
- Không thay đổi dual-gate, Maker≠Checker, dual-write parentages, audit.

**Ngoài phạm vi:**
- Thay đổi logic bên trong provisional-tree (trừ khi hợp nhất sau).
- Thay đổi UX của canvas MFO hiện có.
- Thay đổi schema Prisma (trừ khi cần thêm field flow_id rõ ràng).

## 4. Kiến trúc cửa hứng

```text
NOP APPROVE
    │
    ▼
┌─────────────────────────────────────┐
│  Cửa hứng NOP → MFO (handoff gate)  │
│  - Đọc anchor_level ?? anchor_type  │
│  - Fail-Closed nếu không hợp lệ     │
│  - Map → mfo_flow_id + lotMode      │
│  - Kiểm tra Idempotency             │
│  - Ghi seed chuẩn + mfo_flow_id     │
└─────────────────────────────────────┘
    │
    ▼
MFO Gate 1 / Gate 2 (theo flow đã kích hoạt)
```

Cửa hứng chỉ làm **phân loại + kích hoạt**. Logic Gate 1/2 vẫn nằm phía sau.

## 5. Bảng ánh xạ chính thức

| ANC (từ NOP) | mfo_flow_id | lotMode | Hành vi chính sau Cửa 2 |
|--------------|-------------|---------|--------------------------|
| ANC-0 (UNANCHORED_5L) | UNANCHORED_5L | UNANCHORED | Tạo cụm độc lập, root không cha/mẹ, generation theo granted_generation, không bắt neo |
| ANC-1 (SELF_ANCHOR) | SELF_CLAIM | ANCHORED | Gắn vào member có sẵn (SAME_PERSON), không tạo member mới thừa |
| ANC-2 (SPOUSE_ANCHOR) | SPOUSE_ANCHOR | ANCHORED | Tạo / gợi ý marriage với điểm neo |
| ANC-3 (PARENT_ANCHOR) | PARENT_ANCHOR | ANCHORED | Gắn parentage dưới điểm neo (AS_CHILD_OF_ANCHOR) |
| ANC-4 (ANCESTOR_ANCHOR) | ANCESTOR_BRIDGE | ANCHORED | Dùng SPF cha/mẹ làm nút cầu nối trung gian |
| ANC-ROOT / CLAN_SETUP | CLAN_SETUP | CLAN_SETUP | Khởi tạo dòng họ mới, auto-pass Gate 1 nếu đủ điều kiện |

## 6. Thay đổi kỹ thuật yêu cầu

### 6.1. Hàm resolve trung tâm
Tạo hàm (ví dụ trong `mfo.payload.js` hoặc service handoff):

```js
function resolveMfoFlowFromNop(anchorLevelOrType, seedOrSpaf) {
  // 0. Đọc trường ưu tiên để khớp tuyệt đối với SPAF hiện hành:
  //    raw = anchor_level
  //       ?? anchor_spec?.anchor_level
  //       ?? anchor_type
  //    (áp dụng cho cả seed và spaf)
  // 1. Chuẩn hóa + map alias (nếu có) về mã ANC chuẩn theo bảng Mục 5
  //    Các alias được chấp nhận:
  //    - UNANCHORED_5L  → ANC-0
  //    - SELF_ANCHOR    → ANC-1
  //    - SPOUSE_ANCHOR  → ANC-2
  //    - PARENT_ANCHOR  → ANC-3
  //    - ANCESTOR_ANCHOR→ ANC-4
  //    - CLAN_SETUP     → ANC-ROOT
  // 2. Trả về { mfo_flow_id, lotMode, anchorRelationType, requireAnchorAtGate2 }
  // 3. Fail-Closed nếu sau khi map vẫn không thuộc tập hợp lệ
}
```

### 6.2. Điều chỉnh mfo.gate2.js
- Nhánh `UNANCHORED` + `mfo_flow_id === 'UNANCHORED_5L'`: **không** bắt `resolvedAnchorMemberId`.
- Root Line 0: `father_id`/`mother_id` = null, `generation` = granted_generation, status = `CHINH_THUC`.
- Các flow khác giữ logic anchor hiện có.
- Gate 2 đọc lại `mfo_flow_id` đã lưu, không suy diễn lại.

### 6.3. Điều chỉnh mfo.seed.js
- Seed mode phản ánh đúng flow đã resolve (UN_EP cho ANC-0, EP_LOCKED cho các cấp đã neo, CLAN_SETUP cho ROOT).

### 6.4. Audit
Mọi handoff ghi log: `anchor_level`/`anchor_type` gốc, `mfo_flow_id` đã kích hoạt, correlation_id.

### 6.5. Fail-Closed tại cửa hứng
- Hàm `resolveMfoFlowFromNop` phải nhận cả mã ANC chuẩn lẫn các alias phổ biến mà NOP có thể gửi:
  - `UNANCHORED_5L` → ANC-0
  - `SELF_ANCHOR` → ANC-1
  - `SPOUSE_ANCHOR` → ANC-2
  - `PARENT_ANCHOR` → ANC-3
  - `ANCESTOR_ANCHOR` → ANC-4
  - `CLAN_SETUP` → ANC-ROOT
- Nguồn đọc ưu tiên (để khớp tuyệt đối với code hiện tại `nopHandoff.service.js` dùng `anchor_type` và DA-001 dùng `anchor_level`):
  ```js
  const raw = seed?.anchor_level
    ?? seed?.anchor_spec?.anchor_level
    ?? seed?.anchor_type
    ?? spaf?.anchor_level
    ?? spaf?.anchor_spec?.anchor_level
    ?? spaf?.anchor_type;
  ```
- Sau khi chuẩn hóa/map alias, nếu giá trị vẫn là `null`, rỗng, hoặc không thuộc tập `{ANC-0, ANC-1, ANC-2, ANC-3, ANC-4, ANC-ROOT}`: từ chối handoff, trả lỗi chuẩn `INVALID_NOP_ANCHOR_LEVEL`.
- Tuyệt đối không fallback âm thầm sang `UNANCHORED_5L` hoặc `ANCHORED`.

### 6.6. Persistence của mfo_flow_id
- `mfo_flow_id` phải được lưu bền vững trong seed payload (hoặc trường `meta` / `seed_payload`) tại thời điểm handoff.
- Gate 2 (có thể chạy bất đồng bộ) đọc lại giá trị đã lưu, không suy diễn lại từ `anchor_level`/`anchor_type`.

### 6.7. Idempotency
- Cửa hứng phải chống kích hoạt trùng theo `correlation_id` hoặc `op_case_id`.
- Nếu đã tồn tại seed/plan cho cùng định danh: trả về kết quả hiện có, không tạo mới.

### 6.8. Quy tắc granted_generation cho ANC-0
- Nếu flow là `UNANCHORED_5L` mà NOP chưa cấp `granted_generation`: cửa hứng từ chối với lỗi `GRANTED_GENERATION_REQUIRED`.
- Không mặc định giá trị (null hoặc 1).

## 7. Quy tắc bất biến

- Pure ANC-0 sau Gate 2 là cụm nổi (floating cluster) hợp lệ.
- Không suy diễn lại loại neo bên trong Gate 2.
- Maker ≠ Checker vẫn áp dụng.
- Dual-write parentages chỉ xảy ra khi có quan hệ cha-con thực sự.
- Cửa hứng không thay thế Gate 1 / Gate 2.
- Fail-Closed: dữ liệu không hợp lệ không được phép vào MFO.

## 8. Nghiệm thu (Acceptance Criteria)

1. ANC-0 từ NOP → Gate 2 hoàn tất mà không cần `resolvedAnchorMemberId`.
2. Root của ANC-0 có `father_id`/`mother_id` = null, status = `CHINH_THUC`.
3. ANC-1 không tạo member mới thừa.
4. ANC-2 / ANC-3 / ANC-4 kích hoạt đúng relation type.
5. ANC-ROOT đi vào luồng CLAN_SETUP.
6. Log audit chứa `anchor_level`/`anchor_type` gốc và `mfo_flow_id`.
7. Các case đã neo vẫn qua Gate 2 bình thường như hiện tại.
8. `anchor_level`/`anchor_type` không hợp lệ → trả `INVALID_NOP_ANCHOR_LEVEL`, không tạo seed.
9. Gọi lại handoff cùng `correlation_id` / `op_case_id` không tạo seed/plan trùng.
10. ANC-0 thiếu `granted_generation` → từ chối tại cửa hứng.
11. Hàm resolve đọc đúng theo thứ tự `anchor_level ?? anchor_spec?.anchor_level ?? anchor_type`.

## 9. Thứ tự triển khai đề xuất

1. Thêm hàm `resolveMfoFlowFromNop` (kèm Fail-Closed + đọc `anchor_level ?? anchor_type`).
2. Gắn cửa hứng tại điểm nhận seed từ NOP (entry của seed hoặc Gate 1).
3. Lưu `mfo_flow_id` bền vững vào seed payload.
4. Điều chỉnh điều kiện trong `mfo.gate2.js` cho nhánh UNANCHORED_5L.
5. Cập nhật `mfo.seed.js` để phản ánh flow.
6. Bổ sung kiểm tra Idempotency và `granted_generation`.
7. Bổ sung test case cho 6 cấp ANC + các trường hợp lỗi (bao gồm cả `anchor_type` only).
8. Freeze amendment sau khi UAT.

## 10. Ghi chú

Amendment này không phá vỡ dual-gate hiện tại. Nó chỉ làm rõ điểm kích hoạt từ kết quả đã phân loại của NOP, để MFO chạy đúng luồng tương ứng.

**Đường neo sau cho floating cluster ANC-0:**  
Cụm ANC-0 sau Gate 2 là cụm nổi hợp lệ. Việc gắn vào cây chính sau này được thực hiện thủ công bởi CLAN_ADMIN, tái sử dụng các flow neo hiện có (ANC-3 / ANC-4) hoặc amendment riêng nếu cần. Cụm không bị cô lập vĩnh viễn.

---

*STATUS: Frozen*  
*Ngày cập nhật: 2026-12-26*  
*Phiên bản V1.2: bổ sung quy tắc đọc ưu tiên `anchor_level ?? anchor_spec?.anchor_level ?? anchor_type` (Fail-Closed) để khớp tuyệt đối với SPAF hiện hành trong `nopHandoff.service.js` và cấu trúc chuẩn của NOP-DA-001.*

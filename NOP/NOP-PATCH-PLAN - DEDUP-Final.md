# KẾ HOẠCH PATCH BE & FE — AMENDMENT v1.5 FINAL

> **Nguyên tắc triển khai:**
> 1. **Làm BE trước, FE sau** (đóng băng hợp đồng API rồi mới nối UI).
> 2. **Tạo nhánh Git riêng** (`git checkout -b feat/nop-dedup-v1.5`) trước khi sửa.
> 3. **Cấm dùng regex `node -e` vá JSX** trên file lớn — ưu tiên tách component con sạch (< 250 dòng) hoặc sửa trực tiếp có diff.

---

## PHASE 1: DATABASE & BACKEND (API, Lock, Safety Gates)

### 1.1. Database Migration
* Bảng `merge_logs`: bổ sung cột **`unmerge_expires_at`** (`TIMESTAMPTZ`, mặc định `merged_at + 72h`) và đảm bảo có cột **`status`** (`MERGED` | `UNMERGED`).
* Đảm bảo `before_snapshot` (`JSONB`) **chỉ lưu các trường thuộc tính bị *Fill-missing***, không lưu `parentages` / `marriages`.
* Bảng đơn duyệt / join request: bổ sung/đảm bảo có các trường:
  * `dedup_status` (`PENDING_SCORING` | `COMPLETED`)
  * `confirm_distinct_person` (`BOOLEAN DEFAULT FALSE`)
  * `distinct_candidate_ids` (`JSONB`)
  * `distinct_reason` (`TEXT`)

### 1.2. Chấm điểm trùng lặp (Lock 5s + Async Fallback)
* Gắn distributed lock ngắn hạn theo `tenantId` với **`lock_timeout = 5s`**.
* Nếu quá 5s không lấy được lock → trả **`202 Accepted`** kèm `dedupStatus: "PENDING_SCORING"`, đẩy vào hàng đợi async.
* **Trigger chấm điểm lại:** Chỉ chạy lại khi đơn từ `NEEDS_REVISION` chuyển về `CHO_DUYET` **và** có ít nhất 1 trường định danh thay đổi (`full_name`, `birth_date`, `gender`, `birth_place`, `father_name`, `mother_name`).

### 1.3. API Gộp hồ sơ (`Merge`) — Bổ sung 3 chốt chặn
* Chặn nếu `sourceId` đã ở trạng thái `DA_DUYET` trong luồng NOP.
* **Hard Block** nếu cả `sourceId` và `targetId` đều đã gắn tài khoản `EEU` khác nhau.
* **SSOT Policy:** Không tự chọn khi cả 2 bên có giá trị khác nhau — đẩy toàn bộ vào `ConflictCitationList`.

### 1.4. API Hoàn tác gộp (`POST /api/admin/entity-resolution/unmerge`)
* Quyền: `CLAN_ADMIN` (đúng `tenantId`) hoặc `SYSTEM_ADMIN`.
* Validation: `reason >= 15 ký tự`.
* Chặn **`409 Conflict`**:
  * **`ALREADY_UNMERGED`** (kiểm tra `merge_logs.status` / optimistic lock để chống **concurrent Unmerge** khi 2 Admin bấm cùng lúc).
  * `UNMERGE_WINDOW_EXPIRED` (quá `unmerge_expires_at`).
  * `UNMERGE_BLOCKED_MODIFIED_AFTER_MERGE` (có `parentages` / `marriages` mới tạo/sửa sau `merged_at`).
* **Bọc Transaction bắt buộc:** Toàn bộ 3 bước (mở lại `sourceId`, gỡ các trường *Fill-missing* theo `beforeSnapshot`, hoàn nguyên `userId` nếu có + cập nhật `merge_logs.status = 'UNMERGED'` và ghi thêm log `UNMERGE`) **phải nằm trong 1 Database Transaction duy nhất**. Bất kỳ bước nào lỗi → rollback toàn bộ.

### 1.5. API Gỡ liên kết tài khoản (`POST /api/admin/members/:memberId/unlink-user`)
* Quyền: `CLAN_ADMIN` (đúng `tenantId`) hoặc `SYSTEM_ADMIN`.
* Validation: `reason >= 15 ký tự`, tồn tại `user_member_links` (`status = 'DA_DUYET'`, `deleted_at IS NULL`).
* Chặn **`400 CANNOT_UNLINK_SOLE_ADMIN`** nếu là `CLAN_ADMIN` duy nhất của tenant.
* Xử lý (trong 1 transaction):
  1. Cập nhật `user_member_links`: `status = 'HUY'`, `deleted_at = now()`, `changed_by = adminUserId`.
  2. Thu hồi các grant ủy quyền đang hoạt động liên quan.
  3. **Cập nhật `users.member_id = null`** nếu `user_member_links.is_default = true`.
  4. Ghi `audit_logs` (`action = 'UNLINK_USER'`).
* Sau khi commit transaction:
  * **Thu hồi phiên đăng nhập ngay lập tức:** Gọi hàm `revokeUserSessions(userId)` (invalidate JWT blacklist / xóa toàn bộ refresh token).
  * **Thông báo cho người dùng:** Gửi email/SMS (nếu kênh đã bật) và hiển thị thông báo khi họ đăng nhập lại: *"Tài khoản của bạn đã được gỡ khỏi hồ sơ thành viên. Vui lòng liên hệ Ban Quản trị."*

---

## PHASE 2: FRONTEND (Tách Component Sạch & Nối API)

### 2.1. Màn hình `/admin/approval` (`DedupCheckCard` + `DPF mode="DEDUP"`)
* Tách **`DedupCheckCard.jsx`** (component nhỏ, đặt đầu trang trước Mục I):
  * Polling nhẹ **3–5s** khi `dedupStatus === "PENDING_SCORING"`.
  * Hiển thị cảnh báo đỏ khi `maxScore >= 75` và chưa `confirmDistinctPerson`.
  * Hiển thị nút **`Hoàn tác gộp`** nếu đã gộp và còn trong cửa sổ `unmerge_expires_at` (mở modal nhập `reason >= 15 ký tự` → gọi API `unmerge`).
  * Lắng nghe **`BroadcastChannel`** (và hiện banner `Tải lại` dự phòng) để cập nhật trạng thái khi vừa gỡ liên kết `EEU` ở tab khác.
* Mở rộng **`AdminDoublePersonAnchorComparator.jsx`** hỗ trợ rõ **`mode="DEDUP"`**:
  * **Nhánh 1 (`MERGE`):** Điều hướng sang `/admin/entity-resolution?fromJoinRequest=...&sourceId=...&targetId=...`.
  * **Nhánh 2 (`NEED_EXPLAIN`):** Tự động gom các trường `Lệch` / `Chưa ghi nhận` vào ô bút phê → lưu và chuyển Mục V sang `RETURN_FOR_REVISION`.
  * **Nhánh 3 (`KEEP_DISTINCT`):** Gọi API lưu `confirmDistinctPerson = true` + `distinctReason`.

### 2.2. Màn hình `/admin/entity-resolution` (`EntityResolutionWizard.jsx`)
* Khi API trả **Hard Block trùng `EEU`**, hiển thị cảnh báo đỏ kèm **2 nút mở nhanh**:
  * `/admin/members/:sourceId?returnTo=/admin/approval/:caseId`
  * `/admin/members/:targetId?returnTo=/admin/approval/:caseId`

### 2.3. Màn hình `/admin/members/:id` (Khối `Liên kết tài khoản`)
* Hiển thị thông tin tài khoản đang gắn (`SĐT`, `Email`, `Ngày gắn`, `Trạng thái`) và nút **`Gỡ liên kết tài khoản`**.
* Modal xác nhận cảnh báo mất quyền truy cập (+ cảnh báo hồ sơ MFO đang mở nếu có) + ô nhập lý do $\ge 15$ ký tự.
* Gỡ thành công:
  * Phát tín hiệu **`BroadcastChannel`** về `/admin/approval`.
  * Nếu URL có `?returnTo=...`: **kiểm tra `caseId` còn tồn tại** trước khi hiển thị nút nổi bật **`Quay lại duyệt hồ sơ`**; nếu không còn tồn tại → hiện thông báo *"Hồ sơ không còn tồn tại"* thay vì nút quay lại.

---

## PHASE 3: NGHIỆM THU & CHẠY THỬ (Single-Pass Verification)

1. **Test BE trước** (unit/integration test hoặc Postman):
   * 10 request đồng thời → quá 5s trả `202 PENDING_SCORING`.
   * Gỡ `unlink-user` với lý do < 15 ký tự (`400`), gỡ Admin duy nhất (`400`), gỡ thành công (`200` + `users.member_id = null` + mất phiên ngay + có thông báo).
   * `Unmerge` quá hạn (`409 UNMERGE_WINDOW_EXPIRED`), có quan hệ mới (`409 UNMERGE_BLOCKED_MODIFIED_AFTER_MERGE`), 2 Admin bấm cùng lúc (`409 ALREADY_UNMERGED`), lỗi giữa chừng (rollback sạch transaction), thành công (`200` + log `UNMERGE`).
2. **Chạy `npm run build`** ở FE đảm bảo 0 lỗi cú pháp / import.
3. **Test E2E 3 luồng chính** trên trình duyệt:
   * Luồng `NEED_EXPLAIN` (tự gom trường lệch → Fast-Track Mục V).
   * Luồng `MERGE` gặp Hard Block `EEU` → mở `/admin/members/:id?returnTo=...` → gỡ liên kết → quay lại duyệt → gộp thành công.
   * Luồng `Unmerge` trong vòng 72h.
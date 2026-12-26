# AMENDMENT (v1.5): BỔ SUNG & CHUẨN HÓA CHỨC NĂNG "KIỂM TRA & GỘP HỒ SƠ TRÙNG" (`DEDUP`) TRONG LUỒNG NOP

> **Phạm vi áp dụng:** Cập nhật đồng bộ cho 4 tài liệu cơ bản của quy trình NOP (Nghiệp vụ, UI/UX SSOT, API/Data Contract, QA/Vận hành).  
> **Mục tiêu:** Chuyển chức năng Kiểm tra & Gộp hồ sơ trùng từ mức *cảnh báo phụ (HTTP 422)* thành **cổng kiểm soát số 1 có đầy đủ luật bảo vệ dữ liệu gốc (SSOT), chống Race Condition, xử lý ngoại lệ (bao gồm gỡ liên kết tài khoản `unlink-user`) và hoàn tác an toàn (`Unmerge`) cho `CLAN_ADMIN`**.  
> **Changelog v1.5:** Bổ sung 5 điểm hoàn thiện cho luồng `unlink-user`: tham số `?returnTo=`, chính sách không hoàn tác tự động (ghi chú `relink-user`), đồng bộ trạng thái trung gian (`BroadcastChannel` / banner), thu hồi phiên đăng nhập ngay lập tức, và hướng dẫn khi cả 2 tài khoản đều hợp lệ.

---

## Amendment 1 — Tài liệu Nghiệp vụ & Quy trình (Business Process Specification)

### 1.1. Phân biệt rõ 2 bài toán đối chiếu (`DEDUP` vs `ANCHOR`)
| Tiêu chí | Kiểm tra & Gộp hồ sơ trùng (`mode="DEDUP"`) | Điểm neo chính (`mode="ANCHOR"`) |
|---|---|---|
| **Đối tượng đối chiếu** | **Chính bản thân** người đăng ký (`sourceId` vs ứng viên `targetId` trên Cây Chính) | **Người thân** của người khai (Cha, Mẹ, Ông, Bà, Vợ/Chồng) |
| **Vị trí ưu tiên** | **Đầu trang `/admin/approval`** (Trước cả Mục I–IV) | **Mục III.1** (Tiền nhân & Cách nối vào cây phả hệ) |
| **Mục đích** | Ngăn chặn sinh **bản ghi "bóng ma"** (2 người giống hệt nhau trên Cây Chính) | Xác định đúng **vị trí móc nối** để gắn nhánh mới vào Cây Chính |
| **Hành động khi xác nhận** | Điều hướng sang `/admin/entity-resolution` để hợp nhất (`Soft Merge`) | Ghi nhận điểm nối chính thức (`CONFIRMED_ANCHOR`) |

### 1.2. Nguyên tắc hiệu năng chấm điểm & Chống Race Condition
* **Thời điểm chạy chuẩn:** Backend chạy bộ chấm điểm đa tín hiệu **1 lần duy nhất** khi Guest nộp hồ sơ (`submit NOP`) hoặc đơn chuyển sang `CHO_DUYET`, rồi lưu sẵn `dedupCheck` (`maxScore`, `candidates[]`, `requiresConfirmation`, `scoredAt`) vào DB.
* **Chống Race Condition + Chống nghẽn (bắt buộc):**
  * Dùng khóa ngắn hạn theo `tenantId` (distributed lock / hàng đợi tuần tự hóa nhẹ) với **`lock_timeout = 5s`** khi chấm điểm cho cùng một dòng họ, đảm bảo 2 hồ sơ nộp sát nhau không cùng trỏ sai hoặc bỏ sót nhau.
  * **Fallback khi quá 5s:** Nếu có nhiều hồ sơ nộp đồng thời khiến request sau **không lấy được lock trong 5s**, API lập tức trả về **`202 Accepted`** (trạng thái `dedupStatus: "PENDING_SCORING"`), đẩy tác vụ chấm điểm vào hàng đợi **async** và hiển thị thông báo trên `/admin/approval`: *"Hệ thống đang đối chiếu trùng lặp, vui lòng chờ giây lát..."*.
* **Trigger chấm điểm lại:** Hệ thống **chỉ chạy lại** bộ chấm điểm khi hồ sơ `fromJoinRequest` chuyển từ `NEEDS_REVISION` về lại `CHO_DUYET` sau khi Guest **chỉnh sửa ít nhất 1 trường định danh** (`full_name`, `birth_date`, `gender`, `birth_place`, `father_name`, `mother_name`).
* **Khi Admin mở `/admin/approval`:** Frontend chỉ đọc `dedupCheck` đã lưu sẵn (tải tức thì).

### 1.3. Quy tắc ưu tiên dữ liệu SSOT & Xung đột giá trị
* **SSOT mặc định là `targetId` (Bản ghi gốc trên Cây Chính):** Toàn bộ trường đã có giá trị trên `targetId` (Họ tên chuẩn, Đời thứ, Chi nhánh, quan hệ Cha/Mẹ/Vợ/Chồng/Con) được **giữ nguyên**, không bị `sourceId` tự động ghi đè.
* **Fill-missing (chỉ điền bù trường trống):** Chỉ lấy dữ liệu từ `sourceId` điền sang `targetId` khi trường tương ứng trên `targetId` đang **trống / `null` / `Chưa ghi nhận`**.
* **Khi cả 2 đều có giá trị khác nhau:** Hệ thống **KHÔNG tự động chọn** (kể cả SĐT, Email, Địa chỉ). Toàn bộ được đưa vào **`ConflictCitationList`** ở bước `usePreviewMerge` để Admin rà soát và ghi nhận quyết định tại Cửa 1 ($\ge 15$ ký tự).

### 1.4. Quy tắc biên A: Trạng thái `sourceId` hợp lệ & Tài khoản (`EEU`)
* **Điều kiện trạng thái `sourceId` (bắt buộc):** Trong luồng NOP, **chỉ cho phép gộp khi `sourceId` đang ở trạng thái `CHO_DUYET` hoặc `DRAFT`**. Nếu `sourceId` đã ở trạng thái `DA_DUYET` (đã là `members` chính thức trên Cây Chính) → **chặn gộp trong luồng NOP** và chuyển sang quy trình Entity Resolution riêng ngoài luồng duyệt đơn.
* **Khi `sourceId` đã gắn tài khoản (`EEU`):**
  * `targetId` **CHƯA** gắn tài khoản: Di chuyển (re-link) liên kết `userId` từ `sourceId` sang `targetId`. Hồ sơ tạm `sourceId` chuyển sang trạng thái `MERGED` kèm vết `mergedIntoId = targetId` (**không xóa cứng**).
  * Cả `sourceId` và `targetId` **ĐỀU ĐÃ** gắn tài khoản `EEU` khác nhau: **Hard Block (chặn gộp tự động)**. Admin phải xác minh ngoài luồng, sau đó dùng chức năng **Gỡ liên kết tài khoản (`unlink-user`)** ở tài khoản gắn nhầm tại `/admin/members/:id`, rồi mới quay lại thực hiện gộp.
* **Lưu ý khi cả 2 tài khoản đều hợp lệ (ví dụ: tài khoản cha và tài khoản con cùng thao tác cho 1 hồ sơ):** Admin cần xác định rõ **tài khoản nào là chính chủ được giữ lại**. Tài khoản còn lại sẽ bị gỡ bằng `unlink-user` và cần đăng ký lại/xin gắn lại riêng nếu muốn truy cập sau này.
* **Lưu ý hoàn tác `unlink-user`:** Gỡ liên kết tài khoản **không thể hoàn tác tự động** trong phiên bản hiện tại; nếu gỡ nhầm, Admin phải gắn lại thủ công (hoặc triển khai mở rộng API `POST /api/admin/members/:memberId/relink-user` ở giai đoạn sau).

### 1.5. Quy tắc biên B: Xung đột cấu trúc Cha/Mẹ/Ông/Bà hoặc lệch đời
* **Hard Stop on Structural Conflict:** Không bao giờ tự động cắt nhánh hay ghi đè quan hệ Cha/Mẹ/Ông/Bà của bản ghi gốc `targetId`.
* Khi `usePreviewMerge` phát hiện khác biệt về Cha/Mẹ/Ông/Bà hoặc `GenerationOffsetWarning`, Admin được khuyến nghị chọn **`2. Chưa chắc chắn — Yêu cầu giải trình` (`NEEDS_REVISION`)**.
* Nếu vẫn xác nhận đúng là 1 người, Admin bắt buộc phải xác nhận **Cửa 1 kèm ghi chú $\ge 15$ ký tự** giải thích rõ lý do giữ nguyên quan hệ gốc của `targetId`.

### 1.6. Nguyên tắc Soft Merge & Quy trình Rollback chặt chẽ (`Unmerge Policy`)
* **Nguyên tắc lưu vết (Append-only Audit):** Không xóa cứng `sourceId`, **không xóa/rollback các bản ghi cũ** trong `audit_logs` và `business_process_logs` (`bpl`). Khi hoàn tác, hệ thống **ghi thêm bản ghi mới loại `UNMERGE`** để bảo toàn lịch sử truy vết đầy đủ.
* **Phạm vi `beforeSnapshot`:** `beforeSnapshot` **chỉ chứa các trường thuộc tính của `targetId` đã bị *Fill-missing***, **tuyệt đối KHÔNG chứa và KHÔNG khôi phục đè lên các quan hệ phả hệ (`parentages`, `marriages`)**.
* **Cửa sổ thời gian (`unmerge_expires_at`):** Khi gộp xong, `merge_logs` bắt buộc lưu `unmerge_expires_at` (mặc định **`merged_at + 72h`**, cấu hình được theo tenant). Quá thời điểm này, API Unmerge trả về **`409 Conflict` (`UNMERGE_WINDOW_EXPIRED`)**.
* **Điều kiện an toàn cứng để `CLAN_ADMIN` được phép Unmerge:**
  * Chặn ngay (`409 Conflict`: `UNMERGE_BLOCKED_MODIFIED_AFTER_MERGE`) nếu sau thời điểm `merged_at`, `targetId` **có bất kỳ bản ghi `parentages` hoặc `marriages` nào mới được tạo/sửa**.
  * Bắt buộc nhập **`reason` $\ge 15$ ký tự**.
* **3 bước xử lý tự động trong API Unmerge:**
  1. Mở lại `sourceId` (từ `MERGED` về trạng thái gốc `CHO_DUYET` / `DRAFT`, xóa `mergedIntoId`).
  2. Gỡ các trường đã bị *Fill-missing* trên `targetId` theo đúng `beforeSnapshot`.
  3. Hoàn nguyên liên kết `userId` (`EEU`) nếu có di chuyển, gỡ cờ `mergedCanonicalMemberId` trên `fromJoinRequest`, và **ghi thêm log `UNMERGE`** vào `audit_logs` + `bpl`.

---

## Amendment 2 — Tài liệu Thiết kế Giao diện & Trải nghiệm (UI/UX SSOT)

### 2.1. Card `Kiểm tra & Gộp hồ sơ trùng` (Đầu trang `/admin/approval`)
* Đặt ngay trước **Mục I**, sử dụng cùng vỏ `Accordion` với các Mục I–IV (tiêu đề, icon trạng thái vàng/xanh, nút **Nghe**, nút **Đóng lại/Mở ra**).
* Khi `dedupStatus === "PENDING_SCORING"`: hiển thị trạng thái chờ kèm **polling nhẹ mỗi 3–5 giây** (hoặc WebSocket) để tự động cập nhật sang `COMPLETED`.
* Khi `dedupCheck.maxScore >= 75` (và chưa xác nhận `KEEP_DISTINCT`): hiển thị hộp cảnh báo màu đỏ nhạt kèm nút **`Mở đối chiếu DPF (Soi kỹ 10 chỉ tiêu)`**.
* Nếu hồ sơ đã được gộp (`mergedCanonicalMemberId`) và còn trong cửa sổ `unmerge_expires_at`: hiển thị trạng thái đã hợp nhất kèm nút **`Hoàn tác gộp`**.

### 2.2. Full-Screen Sheet DPF ở chế độ `mode="DEDUP"`
* Nhãn đầu sheet: **`KIỂM TRA & GỘP HỒ SƠ TRÙNG`** (màu đỏ `text-rose-700`).
* Tiêu đề khối kết luận: **`Kết luận đối chiếu trùng lặp danh tính:`** với 3 phương án (`1. MERGE`, `2. NEED_EXPLAIN` khuyên dùng, `3. KEEP_DISTINCT`).
* Khi chọn `2. NEED_EXPLAIN`, tự động gom danh sách chỉ tiêu `Lệch` / `Chưa ghi nhận` điền sẵn vào ô bút phê.

### 2.3. Giao diện xử lý Hard Block & Gỡ liên kết tài khoản (`/admin/members/:id`)
* **Trên `/admin/entity-resolution` khi gặp Hard Block trùng `EEU`:**
  * Hiển thị cảnh báo đỏ kèm 2 nút mở nhanh gắn sẵn query điều hướng quay lại:
    * `/admin/members/:sourceId?returnTo=/admin/approval/:caseId`
    * `/admin/members/:targetId?returnTo=/admin/approval/:caseId`
* **Khối `Liên kết tài khoản` tại `/admin/members/:id`:**
  * Hiển thị: `SĐT`, `Email`, `Ngày gắn`, `Trạng thái`, và nút **`Gỡ liên kết tài khoản`**.
  * Khi bấm: mở modal xác nhận cảnh báo mất quyền truy cập + ô nhập lý do bắt buộc ($\ge 15$ ký tự) + nút `Xác nhận gỡ` / `Hủy`.
  * Nếu thành viên đang có hồ sơ MFO mở: hiển thị cảnh báo *"Hồ sơ MFO đang mở sẽ bị khóa"*.
  * Sau khi gỡ thành công:
    * Ẩn thông tin tài khoản, hiển thị *"Chưa gắn tài khoản"*.
    * Nếu URL có `?returnTo=...`, hiển thị nút nổi bật **`Quay lại duyệt hồ sơ`** dẫn về đúng trang `/admin/approval/:caseId`.
* **Đồng bộ trạng thái trung gian trên `/admin/approval` & `/admin/entity-resolution`:**
  * Sau khi gỡ liên kết thành công, phát tín hiệu qua **`BroadcastChannel`** (nếu trang duyệt đang mở ở tab khác) để tự động làm mới trạng thái Hard Block.
  * Trường hợp dự phòng (cùng tab hoặc trình duyệt không hỗ trợ): hiển thị banner *"Liên kết đã được gỡ. Bấm **Tải lại** để tiếp tục gộp."*

---

## Amendment 3 — Tài liệu Hợp đồng API & State (API & Data Contract)

### 3.1. Ánh xạ 3 lựa chọn trong DPF (`mode="DEDUP"`)
| Lựa chọn trên DPF | Hành động API / Điều hướng | Lưu trữ DB & State `/admin/approval` |
|---|---|---|
| **`1. MERGE`** | Điều hướng sang `/admin/entity-resolution` (`fromJoinRequest`, `sourceId`, `targetId`). | Trả về `mergedCanonicalMemberId = targetId`, `mergeLogId`. |
| **`2. NEED_EXPLAIN`** | Không gọi API gộp. | Tự gom trường lệch vào bút phê, đánh dấu `DEDUP.1 = NEED_EXPLAIN`, chuyển **Mục V** sang `RETURN_FOR_REVISION`. |
| **`3. KEEP_DISTINCT`** | Lưu trực tiếp vào DB bản ghi đơn duyệt. | `confirmDistinctPerson = true`, `distinctCandidateIds[]`, `distinctReason`. |

### 3.2. Hợp đồng API Hoàn tác gộp (`Unmerge`)
* **Endpoint:** `POST /api/admin/entity-resolution/unmerge`
* **Quyền:** `CLAN_ADMIN` (đúng `tenantId`) hoặc `SYSTEM_ADMIN`.
* **Request:** `{ "mergeLogId": "...", "fromJoinRequest": "...", "reason": ">= 15 ký tự" }`
* **Lỗi chặn (`409 Conflict`):** `UNMERGE_WINDOW_EXPIRED`, `UNMERGE_BLOCKED_MODIFIED_AFTER_MERGE`.

### 3.3. Hợp đồng API Gỡ liên kết tài khoản (`unlink-user`)
* **Endpoint:** `POST /api/admin/members/:memberId/unlink-user`
* **Quyền:** `CLAN_ADMIN` (đúng `tenantId`) hoặc `SYSTEM_ADMIN`.
* **Request:**
  ```json
  {
    "reason": "Tài khoản gắn nhầm, chủ nhân thật là người khác. Đã xác minh qua điện thoại."
  }
  ```
* **Validation:** `reason` bắt buộc $\ge 15$ ký tự; `memberId` tồn tại và thuộc `tenantId` của Admin.
* **Xử lý Backend:**
  1. Tìm `user_member_links` với `member_id = memberId`, `status = 'DA_DUYET'`, `deleted_at = null`.
  2. Chặn nếu thành viên là `CLAN_ADMIN` duy nhất của tenant (`400 CANNOT_UNLINK_SOLE_ADMIN`).
  3. Cập nhật `user_member_links`: `status = 'HUY'`, `deleted_at = now()`, `changed_by = adminUserId`.
  4. Tự động thu hồi các grant ủy quyền đang hoạt động liên quan.
  5. Nếu `is_default = true` → cập nhật `users.member_id = null` (nếu đang trỏ đến member này).
  6. **Thu hồi phiên đăng nhập ngay lập tức:** Hủy/blacklist token hoặc session hiện tại của tài khoản bị gỡ. Người dùng sẽ bị đăng xuất ngay và thấy thông báo: *"Tài khoản của bạn đã được gỡ khỏi hồ sơ thành viên. Vui lòng liên hệ Ban Quản trị."*
  7. Ghi `audit_logs`: `table_name = 'user_member_links'`, `action = 'UNLINK_USER'`, `old_data`, `new_data`, `change_reason = reason`, `changed_by = adminUserId`, `correlation_id`.
* **Response (`200 OK`):** `{ "status": "success", "data": { "memberId": "mem-123", "unlinkedUserId": "user-abc", "unlinkedAt": "2026-12-18T14:30:00Z" } }`
* **Mã lỗi:** `404 MEMBER_NOT_FOUND`, `400 NO_USER_LINKED`, `400 REASON_TOO_SHORT`, `400 CANNOT_UNLINK_SOLE_ADMIN`, `403 UNAUTHORIZED`.

---

## Amendment 4 — Tài liệu Kiểm thử & Vận hành (QA / Acceptance Checklist)

1. **Chống Race Condition, Timeout 5s & Auto-refresh:** Nộp đồng thời 10 hồ sơ → quá `5s` trả về `202 Accepted` (`PENDING_SCORING`). FE tự động polling mỗi 3–5s và cập nhật sang `COMPLETED`.
2. **Bảo vệ dữ liệu gốc & Xung đột:** Cả 2 bên đều có SĐT khác nhau → đưa vào `ConflictCitationList`, không tự chọn.
3. **Chặn `sourceId` đã `DA_DUYET`:** Thử gộp `sourceId` đã duyệt chính thức → bị chặn trong luồng NOP.
4. **Chặn xung đột `EEU` & Gỡ liên kết (`unlink-user`):**
   * Gỡ liên kết thành công → `200 OK`, `status = 'HUY'`, có `audit_logs`.
   * Lý do $< 15$ ký tự → `400 REASON_TOO_SHORT`.
   * Thành viên chưa gắn tài khoản → `400 NO_USER_LINKED`.
   * Gỡ `CLAN_ADMIN` duy nhất của tenant → `400 CANNOT_UNLINK_SOLE_ADMIN`.
   * Không có quyền → `403 UNAUTHORIZED`.
   * Phiên đăng nhập của tài khoản bị gỡ bị **thu hồi ngay lập tức** và hiện đúng thông báo yêu cầu liên hệ Ban Quản trị.
   * Sau khi gỡ thành công, URL có `?returnTo=...` hiện nút **`Quay lại duyệt hồ sơ`** dẫn về đúng `/admin/approval/:caseId`.
   * Trạng thái Hard Block trên tab duyệt đang mở được cập nhật qua **`BroadcastChannel`** hoặc banner **`Tải lại`**.
5. **Lưu bền vững `KEEP_DISTINCT`:** Tải lại `/admin/approval` không hiện lại cảnh báo đỏ cho cùng cặp ứng viên.
6. **Chấm điểm lại đúng trigger:** Chỉ chấm lại khi sửa trường định danh từ `NEEDS_REVISION`.
7. **Unmerge bảo toàn quan hệ cũ & chặn quan hệ mới:** Quá `unmerge_expires_at` → `409 UNMERGE_WINDOW_EXPIRED`; có `parentages`/`marriages` mới sau gộp → `409 UNMERGE_BLOCKED_MODIFIED_AFTER_MERGE`; log cũ giữ nguyên và thêm dòng log `UNMERGE`.
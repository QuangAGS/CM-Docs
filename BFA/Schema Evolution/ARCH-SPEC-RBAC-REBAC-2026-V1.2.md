# ĐẶC TẢ KIẾN TRÚC & THAY ĐỔI CƠ SỞ DỮ LIỆU: HỆ THỐNG PHÂN QUYỀN MIỀN NGHIỆP VỤ, SỞ HỮU DỮ LIỆU VÀ RÀNG BUỘC TOÀN VẸN

* **Mã tài liệu:** `ARCH-SPEC-RBAC-REBAC-2026-V1.2`
* **Phiên bản:** `1.2.0-SSOT-SCHEMA-EVOLUTION-APPROVED`
* **Ngày ban hành:** `2026-12-05`
* **Kế thừa & Thay thế:** `ARCH-SPEC-RBAC-REBAC-2026-V1.1` (Đã xử lý trọn vẹn `REVIEW-ARCH-SPEC-RBAC-REBAC-2026-V1.0.md` và xác nhận 2/2 điểm kiểm tra cuối cùng từ `REVIEW-ARCH-SPEC-RBAC-REBAC-2026-V1.1.md`)
* **Phạm vi áp dụng:** Toàn hệ thống Gia Phả Số (`gia-pha-backend`, `gia-pha-frontend` — bao gồm RP/OP, Unified 5L Pipeline MFO, Quản lý Hồ sơ, Quỹ & Tài chính, Tài sản & Từ đường, Sự kiện & Mộ phần)
* **Trạng thái:** **APPROVED — Sẵn sàng triển khai Migration (`prisma/schema.prisma`) & `AuthorityScopeService`**

---

## 0. Biên bản Xác nhận Kiểm tra Schema (`XÁC-01` & `XÁC-02`)

Đối chiếu trực tiếp với tệp `prisma/schema.prisma` hiện hành của dự án:
1. **`XÁC-01` — `members.is_alive`:** **ĐÃ TỒN TẠI** trong model `members` (`is_alive Boolean? @default(true)`). Không cần thêm cột mới khi migration.
2. **`XÁC-02` — `user_member_links.metadata`:** **ĐÃ TỒN TẠI** trong model `user_member_links` (`metadata Json? @default("{}")`). Có thể lưu trực tiếp `secondary_ep_member_ids` mà không cần thêm cột mới.

---

## 1. Mục đích và Lý do thay đổi (Purpose & Rationale)

### 1.1. Mục đích
Tài liệu này xác lập nguồn chân lý duy nhất (SSOT) cho kiến trúc **Quản trị Quyền hạn (Authorization), Quyền sở hữu Dữ liệu (Data Ownership) và Ràng buộc Nghiệp vụ (Business Constraints)** trên toàn hệ thống, thay thế cơ chế kiểm soát phân mảnh hiện tại bằng mô hình thống nhất gắn kết trực tiếp với cấu trúc tổ chức dòng họ (`member_offices`), dấu vết kiến tạo dữ liệu (`members.created_by_member_id`) và ủy quyền động (`profile_edit_grants`).

### 1.2. Lý do kỹ thuật và nghiệp vụ
1. **Sự bất cập của `members.role` tĩnh:**
   * Cột `members.role` (`TRUONG_HO`, `TRUONG_TOC`, `TRUONG_NGANH`, `TRUONG_CHI`, `THANH_VIEN`) hiện tại chỉ lưu được một giá trị đơn nhất tại một thời điểm, không gắn với `branch_id` cụ thể, không có thời hạn nhiệm kỳ (`valid_from` / `valid_to`), không lưu lịch sử kế nhiệm, và không phản ánh được trường hợp một người kiêm nhiệm nhiều vai trò (ví dụ: vừa là *Trưởng chi 2* vừa là *Thủ quỹ toàn họ*).
   * Trong khi `users.role` và `users.status` chỉ nên quản lý quyền truy cập ở **tầng kỹ thuật nền tảng** (`SYSTEM_ADMIN` vs `STANDARD_USER`), việc dùng `members.role` để điều phối các quy trình nghiệp vụ đa cửa (RP/OP, MFO Cửa 1/Cửa 2, Thu/Chi quỹ, Quản lý từ đường) gây ra logic kiểm tra rời rạc và khó kiểm soát phạm vi.
2. **Nhu cầu khóa chặt phạm vi thao tác của End User (EU) qua `members.created_by_member_id`:**
   * Thành viên thường (`New EU` sau khi duyệt RP/OP hoặc `EEU` đã có sẵn trên Sổ Họ) chỉ được phép tìm kiếm, chỉnh sửa và phát triển nhánh phả hệ trong **đúng phạm vi đã đăng ký hoặc do chính mình kiến tạo** (`members.created_by_member_id`), kết hợp với điểm neo được duyệt (`approved_ep_member_id`) và các ủy quyền tường minh (`profile_edit_grants`).
3. **Mở rộng quy mô cho toàn bộ các Business Processes:**
   * Kiến trúc mới cho phép dùng chung một bộ máy kiểm tra quyền (**Policy & Constraint Engine**) cho tất cả các phân hệ hiện tại và tương lai mà không cần sửa đổi cấu trúc bảng lõi mỗi khi thêm nghiệp vụ mới.

---

## 2. Bối cảnh Nghiệp vụ (Business Context)

Hệ thống Gia Phả Số vận hành trong môi trường **đa dòng họ (Multi-Tenant / Multi-Home)** với đặc thù tổ chức phân tầng chặt chẽ:
* **Tầng Hệ thống (`Platform Level`):** Quản trị viên kỹ thuật nền tảng vận hành hạ tầng, duyệt khởi tạo dòng họ (`CLAN_SETUP`), không can thiệp sâu vào nội bộ huyết thống từng họ.
* **Tầng Dòng họ (`Tenant / Clan Level`):** Một tài khoản người dùng (`users`) có thể tham gia nhiều dòng họ khác nhau thông qua `user_member_links` (ví dụ: là *Trưởng chi* ở Họ nội, nhưng chỉ là *Thành viên* ở Họ ngoại).
* **Tầng Tổ chức Nội tộc (`Office & Branch Hierarchy`):** Quyền điều hành của một thành viên bắt nguồn từ **Chức danh đương nhiệm (`member_offices`)** gắn với phạm vi **Toàn họ (`branch_id = NULL`)** hoặc **Một Chi/Ngành cụ thể (`branch_id = B`, bao gồm toàn bộ các chi con đệ quy thông qua cây `branches.parent_id` — quan hệ `BranchTree` sẵn có)**.
* **Tầng Sở hữu Cá nhân & Ủy quyền (`Ownership & Grants`):**
  * **New EU (`EP_LOCKED`):** Đăng ký qua RP/OP và được duyệt điểm nối `EP1` (do EU khai) hoặc `EP2` (do Admin chỉ định). EU bị khóa cứng Đời 0 vào `EP`, chỉ được triển khai đi xuống Đời 1..4 và chỉ được sửa các bản ghi do chính mình tạo (`created_by_member_id = eu.member_id`).
  * **New EU (`UN_EP`):** Đăng ký qua RP/OP nhưng chưa rõ điểm nối; được cấp quyền dựng **duy nhất 1 cây 5L** chờ Cửa 1 đề xuất và Cửa 2 chốt `EP` trước khi ghi sổ thành viên thực.
  * **EEU (`EEU_ANCHORED` vs `EEU_UN_EP`):** Thành viên đã có sẵn trên Sổ Họ. Mặc định chỉ được mở rộng từ hồ sơ của mình hoặc các bản ghi do mình tạo (`created_by_member_id = eeu.member_id`); nếu được ủy quyền dựng nhánh thất lạc chưa rõ điểm nối (`EEU_UN_EP`), bắt buộc phải được cấp quyền tường minh qua `profile_edit_grants`.

---

## 3. Phân tích Khoảng trống (Gap Analysis: Hiện trạng vs Kiến trúc Mục tiêu)

| Mã Gap | Miền / Thành phần | Hiện trạng (`As-Is`) | Mục tiêu (`To-Be`) | Mức độ rủi ro | Giải pháp khắc phục |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **GAP-01** | **Chức danh thành viên (`members.role` vs `member_offices`)** | Tồn tại song song cột tĩnh `members.role` (`members_roles`) và bảng `member_offices`. `member_offices` chưa có `@relation` FK sang `members`, `branches`, `tenants`, `users`, chưa có enum cho `THU_QUY`, `BIEN_SOAN`, `QUAN_LY_TU_DUONG`. | Xóa bỏ hoàn toàn `members.role` và `members_roles` sau giai đoạn Dual-write. Chuẩn hóa `member_offices` làm SSOT duy nhất cho chức danh, có đầy đủ `@relation` FK, hỗ trợ kiêm nhiệm và nhiệm kỳ (`valid_from`, `valid_to`). | **Cao** | Backfill dữ liệu từ `members.role` sang `member_offices` (nếu thiếu `branch_id` thì đặt `branch_id = NULL`), chạy Dual-write 7 ngày rồi drop cột `members.role`. |
| **GAP-02** | **Điểm neo đăng ký RP/OP (`approved_ep_member_id`)** | Điểm neo `EP1`/`EP2` chỉ nằm lồng trong JSON `onboarding_cases.metadata.rap_seed`. Mỗi lần kiểm tra quyền phạm vi của EU phải truy vấn chéo và parse JSON. | Lưu cố định 1 điểm neo huyết thống chính `approved_ep_member_id` kèm `@relation` tới `members` ngay trên bảng `user_member_links` (điểm neo phụ nếu có lưu trong `metadata.secondary_ep_member_ids`). | **Cao** | Thêm cột `approved_ep_member_id` + FK trên `user_member_links`, backfill từ `onboarding_cases` đã duyệt. |
| **GAP-03** | **Quyền sở hữu kiến tạo (`members.created_by_member_id`) & Kế thừa** | Cột `created_by_member_id` đã có FK tự tham chiếu trên `members`, nhưng chưa có index tổng hợp theo `tenant_id`, chưa gắn vào API tìm kiếm/MFO và chưa có cơ chế kế thừa khi người tạo qua đời (`is_alive = false`). | `members.created_by_member_id` trở thành SSOT giới hạn phạm vi mặc định của EU; có cơ chế **Fallback kế thừa tự động** về Trưởng chi/Trưởng họ khi người tạo qua đời hoặc tài khoản bị vô hiệu hóa. | **Nghiêm trọng** | Tạo `idx_members_tenant_creator_member`, triển khai `resolveEffectiveOwner()` trong `AuthorityScopeService` và ép gán `created_by_member_id` lúc Cửa 2 `commit`. |
| **GAP-04** | **Ủy quyền động đa miền (`profile_edit_grants`) & Vòng đời hết hạn** | Bảng `profile_edit_grants` chưa có `@relation` FK, `profile_grant_scope` mới chỉ có 2 giá trị (`PROFILE`, `BRANCH_PROFILE`), chưa có `quota` / `used_count` và chưa quy định xử lý khi grant hết hạn giữa chừng. | Hoàn thiện `@relation` FK, mở rộng `profile_grant_scope` cho toàn bộ các miền (`SUBTREE_EXPAND`, `UNANCHORED_5L`, `FUND_MANAGE`, `ASSET_WORSHIP_MANAGE`, `EVENT_MANAGE`), bổ sung `quota` / `used_count` và quy tắc bảo vệ phiếu đã `SUBMITTED`. | **Cao** | Cập nhật model `profile_edit_grants` và enum `profile_grant_scope`; khóa sửa nếu `DRAFT` khi grant hết hạn, nhưng giữ nguyên thẩm định nếu phiếu đã `SUBMITTED`. |
| **GAP-05** | **Tầng thực thi chính sách tập trung & Audit Trail** | Logic phân quyền kiểm tra rải rác bằng `users.role` (`CLAN_ADMIN`, `EDITOR`); chưa xử lý ngoại lệ `Maker != Checker` khi kiêm nhiệm và chưa quy định ghi `audit_logs` cho thay đổi chức danh/grant. | Một module `AuthorityScopeService` duy nhất giải quyết cả quyền chức danh (`member_offices` + cây `branches.parent_id`), sở hữu (`created_by_member_id`), đối tượng (`assets.manager_id`, `events.organizer_id`) và ủy quyền (`profile_edit_grants`), đồng thời ghi `audit_logs` & `business_process_logs`. | **Nghiêm trọng** | Xây dựng `AuthorityScopeService` làm guard chuẩn trước mọi thao tác đọc nhạy cảm và ghi dữ liệu; bắt buộc ghi `audit_logs` khi thay đổi `member_offices` và `profile_edit_grants`. |

---

## 4. Kiến trúc Phân quyền & Ràng buộc 4 Tầng (SSOT Architecture)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 1: TƯ CÁCH DÒNG HỌ (user_member_links)                                 │
│ Xác định (user_id, tenant_id) -> member_id, status = DA_DUYET,              │
│ approved_ep_member_id (1 điểm neo huyết thống chính từ RP/OP).              │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 2: CHỨC DANH ĐƯƠNG NHIỆM (member_offices)                              │
│ Lọc status = HIEU_LUC & valid_from <= today <= COALESCE(valid_to, ∞).       │
│ • Cấp Toàn họ (branch_id = NULL): TRUONG_HO, TRUONG_TOC, THU_QUY, BIEN_SOAN │
│ • Cấp Chi/Ngành (branch_id = B): TRUONG_NGANH, TRUONG_CHI, TRUONG_BRANCH    │
│   (Mở rộng đệ quy toàn bộ chi con qua branches.parent_id / BranchTree).      │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 3: SỞ HỮU DỮ LIỆU, KẾ THỪA & ỦY QUYỀN ĐỘNG                             │
│ • Ownership SSOT: members.created_by_member_id = eu.member_id               │
│ • Fallback Kế thừa: Nếu creator qua đời (is_alive = false) hoặc user khóa   │
│   -> tự động kế thừa quyền quản trị cho TRUONG_CHI(branch_id) / TRUONG_HO.  │
│ • Direct Object Assignment: assets.manager_id, events.organizer_id          │
│ • Explicit Grants: profile_edit_grants (status = HIEU_LUC, chưa hết hạn)    │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 4: BỘ MÁY RÀNG BUỘC NGHIỆP VỤ & AUDIT (Policy & Constraint Engine)     │
│ • Kiểm soát Tìm kiếm, Xem riêng tư, Lập MFO 5L, Duyệt Cửa 1/2, Quỹ, Tài sản │
│ • Ghi vết bắt buộc vào audit_logs & business_process_logs                   │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 4.1. Ma trận ánh xạ Chức danh & Quyền sở hữu vào các Business Processes

| Chủ thể (`Actor`) | Nguồn xác thực SSOT | Phạm vi Dữ liệu (`Scope`) | Quyền trên các Quy trình Nghiệp vụ (`Business Processes`) | Ràng buộc Cứng (`Business Constraints`) |
| :--- | :--- | :--- | :--- | :--- |
| **Trưởng họ / Trưởng tộc** | `member_offices` (`office IN [TRUONG_HO, TRUONG_TOC]`, `status = HIEU_LUC`) | Toàn bộ `tenant_id` | • **Cửa 2 MFO:** Phê duyệt cuối, chốt `Solid Box` cho `UN_EP`, ghi sổ `staging -> members`.<br>• **RP/OP:** Duyệt gia nhập, chỉ định `EP2`, cấp `profile_edit_grants`.<br>• Bổ nhiệm/thu hồi `member_offices`. | • Không ghi sổ lô `UN_EP` khi `resolvedAnchorMemberId == NULL`.<br>• **Maker != Checker:** Nếu trong `tenant_id` có người khác giữ quyền Cửa 2 thì bắt buộc người khác duyệt; nếu chỉ có duy nhất 1 người giữ quyền Cửa 2 thì cho tự duyệt kèm bắt buộc ghi `review_note` và log `self_approved: true`. |
| **Trưởng ngành / Trưởng chi** | `member_offices` (`office IN [TRUONG_NGANH, TRUONG_CHI, TRUONG_BRANCH]`, `branch_id = B`, `status = HIEU_LUC`) | Nhánh `B` và toàn bộ chi con đệ quy (`BranchTree` qua `branches.parent_id`) | • **Cửa 1 MFO:** Thẩm định khung 5L nộp vào nhánh `B`, đề xuất `Dotted Box`, gắn cờ trùng lặp.<br>• Cập nhật thành viên, mộ phần, sự kiện trong nhánh `B`.<br>• Kế thừa quản trị nhánh khi người tạo ban đầu qua đời (`is_alive = false`). | • Không được thao tác dữ liệu thuộc nhánh khác ngoài cây con của `B`.<br>• Không ghi sổ trực tiếp vào Cây Chính nếu chưa qua Cửa 2. |
| **Thủ quỹ / Ban biên soạn / Quản lý từ đường** | `member_offices` (`THU_QUY`, `BIEN_SOAN`, `QUAN_LY_TU_DUONG`) hoặc `assets.manager_id` / `events.organizer_id` | Toàn họ hoặc đúng `branch_id` / `asset_id` / `event_id` được giao | • `THU_QUY`: Lập/duyệt giao dịch `fund_transactions`.<br>• `BIEN_SOAN`: Chuẩn hóa gia phả, nguồn sử liệu (`sources`, `citations`).<br>• `QUAN_LY_TU_DUONG`: Quản lý `assets`, `worships`, `graves`. | • `THU_QUY` không được sửa cây phả hệ; `BIEN_SOAN` không được duyệt chi quỹ. |
| **Thành viên thường (`New EU` & `EEU`)** | `user_member_links` + `members.created_by_member_id` + `profile_edit_grants` | `AllowedScope(EU)` = `{eu.member_id, approved_ep_member_id}` $\cup$ `{m | m.created_by_member_id = eu.member_id}` $\cup$ `ActiveGrants` | • Tìm kiếm và chọn thành viên trong `AllowedScope(EU)`.<br>• Lập khung MFO 5L trong phạm vi đăng ký.<br>• Cập nhật thông tin cá nhân và các nút do mình tạo. | • **Quy tắc nút `approved_ep_member_id`:** EU được phép tạo **hôn phối (`marriages`)** và **con (`members` / `parentages`)** gắn với `EP` (bản ghi mới lưu `created_by_member_id = eu.member_id`), nhưng **cấm sửa/xóa bản ghi gốc của `EP`** nếu `EP.created_by_member_id != eu.member_id`.<br>• Mọi `members` mới sinh ra qua Cửa 2 bắt buộc ghi `created_by_member_id = eu.member_id`. |

---

## 5. Quy tắc Vận hành Vòng đời & Ràng buộc Kỹ thuật (Edge Cases & Policy Engine)

### 5.1. Quy tắc Kế thừa Quyền sở hữu (`resolveEffectiveOwner`)
* Cột `members.created_by_member_id` mang tính lịch sử bất biến — **không tự động ghi đè** khi người tạo qua đời hoặc chuyển giao quyền.
* Khi kiểm tra quyền chỉnh sửa trên một bản ghi `M`, `AuthorityScopeService` đánh giá qua hàm `resolveEffectiveOwner(M)`:
  1. Nếu `M.created_by_member_id` vẫn còn sống (`creator.is_alive === true`) và tài khoản `users` liên kết đang hoạt động (`status = DA_DUYET`, `deleted_at = NULL`) $\rightarrow$ quyền sở hữu thuộc về `M.created_by_member_id`.
  2. Nếu người tạo đã qua đời (`creator.is_alive === false`) hoặc tài khoản bị khóa/xóa $\rightarrow$ quyền quản trị bản ghi `M` tự động fallback về **`TRUONG_CHI` đương nhiệm của `M.branch_id`** (hoặc chi cha gần nhất trên `BranchTree`), và nếu chi chưa có Trưởng chi thì fallback về **`TRUONG_HO` / `TRUONG_TOC`**.
  3. Trường hợp cao niên muốn chuyển giao quyền chăm sóc nhánh cho con/cháu khi còn sống $\rightarrow$ cấp bản ghi `profile_edit_grants` (`scope = SUBTREE_EXPAND`, `target_member_id = M.id`).

### 5.2. Định nghĩa Chi tiết Các Giá trị `profile_grant_scope`

| Giá trị Enum (`profile_grant_scope`) | Đối tượng áp dụng | Khác biệt với quyền mặc định (`created_by_member_id`) |
| :--- | :--- | :--- |
| `PROFILE` | 1 thành viên cụ thể (`target_member_id`) | Cho phép sửa thông tin cá nhân của 1 người dù không phải do người được cấp tạo ra. |
| `BRANCH_PROFILE` | Toàn bộ 1 chi (`target_branch_id`) | Cho phép sửa thông tin nhân thân các thành viên thuộc chi đó (không bao gồm thay đổi cấu trúc huyết thống). |
| `SUBTREE_EXPAND` | 1 nút gốc (`target_member_id`) hoặc 1 chi (`target_branch_id`) | Mở rộng toàn diện: cho phép **cả sửa thông tin lẫn thêm vợ/chồng, con cháu** cho các thành viên đã có sẵn từ trước thuộc nhánh/hậu duệ đó. |
| `UNANCHORED_5L` | Toàn họ (`tenant_id`), kiểm soát bằng `quota` / `used_count` | Cấp phép cho `New EU` hoặc `EEU` dựng **1 cây phả hệ 5 đời chưa nối (`UN_EP`)** chờ Cửa 1/Cửa 2 thẩm định điểm nối. |
| `FUND_MANAGE` | Quỹ dòng họ / chi | Cho phép lập/quản lý thu chi quỹ trong thời hạn ủy quyền. |
| `ASSET_WORSHIP_MANAGE` | Tài sản / Từ đường / Mộ phần | Cho phép cập nhật thông tin di vật, từ đường, mộ phần. |
| `EVENT_MANAGE` | Sự kiện dòng họ | Cho phép tổ chức và cập nhật sự kiện. |

### 5.3. Vòng đời Hồ sơ MFO khi `profile_edit_grants` Hết hạn hoặc Bị Thu hồi
* **Khi hồ sơ đang ở `DRAFT` / `FAMILY_TREE_DRAFT`:** Nếu grant hết hạn (`expires_at < now()`) hoặc bị chuyển sang `THU_HOI`, hệ thống khóa nút lưu/nộp trên Canvas và thông báo để EU xin gia hạn.
* **Khi hồ sơ đã `SUBMITTED` / `UNDER_REVIEW` (đã vào hàng đợi Cửa 1 hoặc Cửa 2):** **Không tự động hủy hồ sơ.** Hồ sơ vẫn giữ nguyên trong hàng đợi để Trưởng chi (Cửa 1) và Trưởng họ (Cửa 2) hoàn tất thẩm định; nếu Cửa 1/Cửa 2 trả về sửa (`NEEDS_REVISION`), EU cần được cấp lại grant hiệu lực mới có thể chỉnh sửa và nộp lại.

### 5.4. Ghi vết Kiểm toán Bắt buộc (`Audit Trail`)
Tận dụng trực tiếp 2 bảng `audit_logs` và `business_process_logs` sẵn có trong `schema.prisma`:
* Mọi thao tác bổ nhiệm, gia hạn, hết nhiệm hoặc thu hồi trên `member_offices` bắt buộc ghi 1 bản ghi vào `audit_logs` (`table_name = 'member_offices'`, `old_data`, `new_data`, `change_reason`, `changed_by`, `correlation_id`).
* Mọi thao tác cấp, duyệt, từ chối hoặc thu hồi trên `profile_edit_grants` bắt buộc ghi vào `audit_logs` (`table_name = 'profile_edit_grants'`) và `business_process_logs`.

---

## 6. Chi tiết Thay đổi Cơ sở Dữ liệu (`prisma/schema.prisma`)

```prisma
// ============================================================================
// 1. MODEL members: Bỏ cột `role`, giữ `created_by_member_id` làm SSOT sở hữu
// ============================================================================
model members {
  id                   String                 @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  is_clan              Boolean?               @default(true)
  branch_id            String?                @db.VarChar(36)
  full_name            String                 @db.VarChar(255)
  // ... (các trường nhân thân giữ nguyên, bao gồm is_alive Boolean? @default(true)) ...
  status               members_status         @default(DU_BI)
  // <2026-12-05> Đã loại bỏ `role members_roles?` — chuyển sang bảng `member_offices` (SSOT)

  created_by           String?                @db.VarChar(36)
  created_by_member_id String?                @db.VarChar(36)
  created_by_user      users?                 @relation("members_created_by", fields: [created_by], references: [id], onUpdate: NoAction)
  created_by_member    members?               @relation("members_created_by_member", fields: [created_by_member_id], references: [id], onUpdate: NoAction)
  created_members      members[]              @relation("members_created_by_member")

  // Relations mới với chức danh, ủy quyền & điểm neo EP
  offices              member_offices[]       @relation("MemberOffices")
  grants_received      profile_edit_grants[]  @relation("GrantGranteeMember")
  grants_granted       profile_edit_grants[]  @relation("GrantGrantorMember")
  grants_on_target     profile_edit_grants[]  @relation("GrantTargetMember")
  ep_for_user_links    user_member_links[]    @relation("UmlApprovedEpMember")

  // Index phục vụ truy vấn phạm vi sở hữu của EU (SSOT Scope Control)
  @@index([tenant_id, created_by_member_id, deleted_at], map: "idx_members_tenant_creator_member")
  @@map("members")
}

// ============================================================================
// 2. MODEL user_member_links: Bổ sung điểm neo đăng ký RP/OP (approved_ep_member_id)
// ============================================================================
model user_member_links {
  // ... (các trường hiện có giữ nguyên, bao gồm metadata Json? @default("{}")) ...
  approved_ep_member_id String?   @db.VarChar(36)
  approved_ep_member    members?  @relation("UmlApprovedEpMember", fields: [approved_ep_member_id], references: [id], onDelete: SetNull, onUpdate: NoAction, map: "fk_uml_approved_ep_member")

  @@index([approved_ep_member_id], map: "idx_uml_approved_ep_member")
  @@map("user_member_links")
}

// ============================================================================
// 3. MODEL member_offices: Nguồn chân lý duy nhất cho Chức danh & Nhiệm kỳ
// ============================================================================
model member_offices {
  id           String               @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id    String               @db.VarChar(36)
  member_id    String               @db.VarChar(36)
  office       member_office_code
  branch_id    String?              @db.VarChar(36)
  status       member_office_status @default(HIEU_LUC)
  valid_from   DateTime             @db.Date
  valid_to     DateTime?            @db.Date
  appointed_by String?              @db.VarChar(36)
  note         String?              @db.VarChar(255)
  created_at   DateTime             @default(now()) @db.Timestamptz(6)
  updated_at   DateTime             @default(now()) @updatedAt @db.Timestamptz(6)
  changed_by   String?              @db.VarChar(36)
  deleted_at   DateTime?            @db.Timestamptz(6)

  tenant       tenants              @relation(fields: [tenant_id], references: [id], onDelete: Restrict, map: "fk_mo_tenant")
  member       members              @relation("MemberOffices", fields: [member_id], references: [id], onDelete: Restrict, map: "fk_mo_member")
  branch       branches?            @relation(fields: [branch_id], references: [id], onDelete: SetNull, map: "fk_mo_branch")
  appointer    users?               @relation("MemberOfficeAppointer", fields: [appointed_by], references: [id], onDelete: SetNull, map: "fk_mo_appointer")

  @@index([tenant_id, member_id, status], map: "idx_mo_tenant_member_status")
  @@index([tenant_id, branch_id, office, status], map: "idx_mo_tenant_branch_office_status")
  @@index([deleted_at], map: "idx_mo_deleted_at")
  @@map("member_offices")
}

// ============================================================================
// 4. MODEL profile_edit_grants: Ủy quyền phạm vi động đa miền nghiệp vụ
// ============================================================================
model profile_edit_grants {
  id                String               @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id         String               @db.VarChar(36)
  target_member_id  String?              @db.VarChar(36)
  target_branch_id  String?              @db.VarChar(36)
  grantor_member_id String?              @db.VarChar(36)
  grantee_member_id String?              @db.VarChar(36)
  grantee_user_id   String?              @db.VarChar(36)
  scope             profile_grant_scope  @default(PROFILE)
  status            profile_grant_status @default(CHO_DUYET)
  quota             Int?                 @default(1)
  used_count        Int                  @default(0)
  expires_at        DateTime?            @db.Timestamptz(6)
  reason            String?              @db.VarChar(255)
  approved_by       String?              @db.VarChar(36)
  decided_at        DateTime?            @db.Timestamptz(6)
  created_at        DateTime             @default(now()) @db.Timestamptz(6)
  updated_at        DateTime             @default(now()) @updatedAt @db.Timestamptz(6)
  changed_by        String?              @db.VarChar(36)
  deleted_at        DateTime?            @db.Timestamptz(6)

  tenant            tenants              @relation(fields: [tenant_id], references: [id], onDelete: Restrict, map: "fk_peg_tenant")
  targetMember      members?             @relation("GrantTargetMember", fields: [target_member_id], references: [id], onDelete: Cascade, map: "fk_peg_target_member")
  targetBranch      branches?            @relation(fields: [target_branch_id], references: [id], onDelete: Cascade, map: "fk_peg_target_branch")
  grantorMember     members?             @relation("GrantGrantorMember", fields: [grantor_member_id], references: [id], onDelete: SetNull, map: "fk_peg_grantor_member")
  granteeMember     members?             @relation("GrantGranteeMember", fields: [grantee_member_id], references: [id], onDelete: Cascade, map: "fk_peg_grantee_member")
  granteeUser       users?               @relation("GrantGranteeUser", fields: [grantee_user_id], references: [id], onDelete: Cascade, map: "fk_peg_grantee_user")
  approver          users?               @relation("GrantApprover", fields: [approved_by], references: [id], onDelete: SetNull, map: "fk_peg_approver")

  @@index([tenant_id, grantee_member_id, status], map: "idx_peg_tenant_grantee_member")
  @@index([tenant_id, grantee_user_id, status], map: "idx_peg_tenant_grantee_user")
  @@index([target_member_id], map: "idx_peg_target_member")
  @@index([target_branch_id], map: "idx_peg_target_branch")
  @@map("profile_edit_grants")
}

// ============================================================================
// 5. ENUMS MỞ RỘNG (Bỏ `members_roles`)
// ============================================================================
enum member_office_code {
  TRUONG_HO
  TRUONG_TOC
  TRUONG_NGANH
  TRUONG_CHI
  TRUONG_BRANCH
  THU_QUY
  BIEN_SOAN
  QUAN_LY_TU_DUONG
}

enum profile_grant_scope {
  PROFILE
  BRANCH_PROFILE
  SUBTREE_EXPAND
  UNANCHORED_5L
  FUND_MANAGE
  ASSET_WORSHIP_MANAGE
  EVENT_MANAGE
}
```

---

## 7. Ví dụ Minh họa Thực tế (End-to-End Scenarios)

### Ví dụ 1: `New EU` đăng ký qua RP/OP với điểm nối `EP1` (Khóa Đời 0 & Giới hạn phạm vi theo `created_by_member_id`)
* **Bối cảnh:** Bác Nguyễn Văn A (`member_id = M_A`) đăng ký vào Họ Nguyễn, khai cha là cụ Nguyễn Văn B (`M_B` — đã có trên Sổ Họ, do Ban biên soạn tạo trước đó nên `M_B.created_by_member_id = M_ADMIN`). Admin phê duyệt RP/OP:
  * `user_member_links`: `member_id = M_A`, `approved_ep_member_id = M_B`, `status = DA_DUYET`.
  * Trên bảng `members`: `M_A.created_by_member_id = M_A`.
* **Hành vi thực thi của hệ thống:**
  1. **Mở Canvas 5L (`/op/mfo/plans/new`):** Hệ thống khóa cứng Đời 0 vào `M_B` (`EP_LOCKED`).
  2. **Kiểm tra quyền trên từng nút:**
     * Nút `M_B` (Đời 0): Vì `M_B.created_by_member_id (M_ADMIN) != M_A`, bác A được phép **khai bổ sung mẹ (hôn phối của `M_B`) và anh chị em ruột (con của `M_B`)**, nhưng **bị khóa nút Sửa/Xóa** thông tin gốc của cụ `M_B`. Bản ghi hôn phối/con mới tạo ra lưu `created_by_member_id = M_A`.
     * Nút `M_A` (Đời 1) và các con của bác A (`M_C`, `M_D` tạo ở đợt trước): Vì `created_by_member_id == M_A`, bác A có toàn quyền **Sửa thông tin & Phát triển tiếp Đời 2..4**.
     * Các chú/bác khác của `M_B` (do chi khác nhập liệu, `created_by_member_id = M_KHAC`): Hiển thị ở chế độ **Chỉ xem (`readOnly`)** để giữ ngữ cảnh gia đình, bác A không thể sửa hay xóa.
  3. **Tìm kiếm trên Sổ Họ (`OpMemberSearchPage`):** API chỉ trả về các thành viên nằm trong tập `{M_A, M_B} ∪ {created_by_member_id = M_A}` — bác A không thể tìm hay chọn nhầm thành viên của chi khác.

### Ví dụ 2: `EEU` được Trưởng họ ủy quyền dựng một nhánh thất lạc (`EEU_UN_EP`)
* **Bối cảnh:** Anh Trần Văn X (`M_X`) là thành viên chính thức của Chi 1 (không giữ chức danh trong `member_offices`), nhưng nắm rõ gia phả của một nhánh thất lạc ở miền Nam chưa nối được vào Cây Chính.
* **Hành vi thực thi của hệ thống:**
  1. Trưởng họ (`member_offices.office = TRUONG_HO`) tạo bản ghi trong `profile_edit_grants`:
     * `grantee_member_id = M_X`, `scope = UNANCHORED_5L`, `quota = 1`, `used_count = 0`, `status = HIEU_LUC`.
  2. Anh X mở `/op/mfo/plans/new`, hệ thống nhận diện `EEU_UN_EP`, cho phép dựng **duy nhất 1 cây 5L** liên thông từ Đời 0 đến Đời 4 và trình lên Cửa 1.
  3. Tại **Cửa 1**, Trưởng chi nhìn thấy huy hiệu định danh: *Người lập: Trần Văn X (Chi 1 — Thành viên) | Nguồn: `EEU_UN_EP` (Ủy quyền nhánh riêng)*, thẩm định và đề xuất điểm neo giả thuyết (`Dotted Box`).
  4. Tại **Cửa 2**, Trưởng họ chốt điểm neo chính thức (`Solid Box`), hệ thống ghi sổ toàn bộ cây 5L vào bảng `members`, tự động gán **`created_by_member_id = M_X`** cho tất cả thành viên mới sinh ra và tăng `used_count = 1` (đóng quyền `UNANCHORED_5L`). Từ đó về sau, anh X mặc nhiên có quyền chăm sóc và cập nhật nhánh mình vừa dựng nhờ `created_by_member_id = M_X`.

### Ví dụ 3: Kiểm soát chéo giữa Trưởng chi (`TRUONG_CHI`) và Thủ quỹ (`THU_QUY`)
* **Bối cảnh:** Ông Lê Văn Y giữ chức danh `TRUONG_CHI` của Chi 3 (`branch_id = B_CHI3`, `valid_from = 2025-01-01`, `valid_to = 2028-12-31`, `status = HIEU_LUC`). Bà Lê Thị Z giữ chức danh `THU_QUY` toàn họ (`branch_id = NULL`, `status = HIEU_LUC`).
* **Hành vi thực thi của hệ thống:**
  * Khi ông Y mở danh sách chờ duyệt Cửa 1 MFO: Hệ thống tự động lọc các phiếu thuộc `B_CHI3` và các chi con của `B_CHI3` (duyệt cây `branches.parent_id` trong RAM theo `tenant_id`). Ông Y không thấy và không thể duyệt phiếu của Chi 1 hay Chi 2.
  * Khi ông Y bấm vào phân hệ Quỹ (`funds`): Ông Y chỉ có quyền xem báo cáo thu/chi công khai, nút *Tạo phiếu chi* bị khóa vì ông không có chức danh `THU_QUY` hay grant `FUND_MANAGE`.
  * Ngược lại, bà Z có quyền lập/duyệt giao dịch trong `fund_transactions`, nhưng không có quyền duyệt Cửa 1 hay Cửa 2 của cây phả hệ.

---

## 8. Kế hoạch Chuyển đổi Dữ liệu (Zero-Downtime Migration Plan — 6 Bước)

| Bước | Nội dung thực thi | Cơ chế An toàn & Rollback |
| :--- | :--- | :--- |
| **Bước 0** | Backup toàn bộ bảng `members`, `user_member_links`, `member_offices`, `profile_edit_grants` trước khi chạy migration. | Restore trực tiếp từ bản sao lưu DB nếu có sự cố. |
| **Bước 1** | Cập nhật `prisma/schema.prisma`: thêm các `@relation` FK, mở rộng enums (`member_office_code`, `profile_grant_scope`), thêm cột `approved_ep_member_id` trên `user_member_links`, thêm `quota`/`used_count` trên `profile_edit_grants` và index `idx_members_tenant_creator_member`. **Chưa xóa cột `members.role`.** | Revert migration bước 1 (drop các cột/index mới thêm). |
| **Bước 2** | Chạy script Backfill:<br>• Chuyển các bản ghi `members` có `role IS NOT NULL AND role != 'THANH_VIEN'` sang `member_offices` (`status = 'HIEU_LUC'`, `valid_from = COALESCE(created_at::date, CURRENT_DATE)`). Nếu bản ghi thiếu `branch_id` thì đặt `branch_id = NULL`.<br>• Đồng bộ `approved_ep_member_id` sang `user_member_links` từ các hồ sơ `onboarding_cases` đã duyệt ở chế độ `EP_LOCKED`. | Xóa các bản ghi `member_offices` có `note = 'MIGRATED_FROM_MEMBERS_ROLE'`. |
| **Bước 3** | Kích hoạt **Dual-Write** ở Backend: mọi thao tác bổ nhiệm/sửa chức danh đều ghi đồng thời vào `member_offices` và cập nhật `members.role` (tương thích ngược). | Tắt cờ Dual-write trong cấu hình dịch vụ. |
| **Bước 4** | Chạy script đối soát (`Verify & Audit`) so sánh 100% chức danh đương nhiệm giữa `member_offices` và `members.role` trên tất cả `tenant_id`. | Bổ sung các bản ghi còn lệch trước khi chuyển luồng đọc. |
| **Bước 5** | Triển khai **`AuthorityScopeService`** (Switch Read): đọc quyền từ `member_offices` + `created_by_member_id` + `profile_edit_grants` (có fallback đọc `members.role` nếu `member_offices` trống trong giai đoạn chuyển tiếp). | Đảo cờ đọc ngược lại `members.role` nếu phát hiện bất thường. |
| **Bước 6** | Sau **7 ngày** vận hành ổn định không lỗi: chạy migration cuối cùng **drop cột `members.role` và enum `members_roles`**, đồng thời gỡ bỏ nhánh fallback cũ. | Restore cột `members.role` từ bản backup Bước 0 nếu cần. |
# ĐẶC TẢ KIẾN TRÚC & THAY ĐỔI CƠ SỞ DỮ LIỆU (SSOT): HỆ THỐNG PHÂN QUYỀN MIỀN NGHIỆP VỤ, SỞ HỮU DỮ LIỆU, KHAI BÁO ĐA CỤM VÀ NGUỒN SỬ LIỆU

* **Mã tài liệu:** `ARCH-SPEC-RBAC-REBAC-2026-V1.3`
* **Phiên bản:** `1.3.0-SSOT-UNIFIED-FINAL`
* **Ngày ban hành:** `2026-12-05`
* **Kế thừa & Thay thế:** `ARCH-SPEC-RBAC-REBAC-2026-V1.2` (Tích hợp Review V1.0 & V1.1, bổ sung `ANCHORED_SUBTREE` > 5L, Multi-Cluster `UN_EP` cho dòng họ đứt đoạn và khớp nối Nguồn sử liệu với `FTDI-PRACTICAL-SPEC-1.0.5`)
* **Phạm vi áp dụng:** Toàn hệ thống Gia Phả Số (`gia-pha-backend`, `gia-pha-frontend` — bao gồm RP/OP, Unified 5L Pipeline MFO, Khai báo Chi/Nhánh > 5L, Đa cụm `UN_EP`, Hồ sơ, Quỹ, Tài sản/Từ đường, Sự kiện, Mộ phần)
* **Xác nhận Schema thực tế:** `XÁC-01` (`members.is_alive`: Đạt) • `XÁC-02` (`user_member_links.metadata`: Đạt) • `XÁC-03` (`branches.origin_member_id` & `branches.max_generation_span`: Đạt)
* **Trạng thái:** **APPROVED — Sẵn sàng triển khai Migration (`prisma/schema.prisma`) & `AuthorityScopeService`**

---

## 1. Bảng Thuật ngữ và Từ viết tắt (Glossary & Acronyms)

Để đảm bảo thống nhất tuyệt đối giữa đội ngũ phát triển (Backend, Frontend, Data) và các bên thẩm định nghiệp vụ dòng họ, các thuật ngữ và từ viết tắt dưới đây được chuẩn hóa làm quy ước xuyên suốt tài liệu:

| Thuật ngữ / Viết tắt | Tên đầy đủ / Nghĩa tiếng Việt | Định nghĩa Chuẩn hóa trong Hệ thống |
| :--- | :--- | :--- |
| **SSOT** | Single Source of Truth *(Nguồn chân lý duy nhất)* | Bảng hoặc trường dữ liệu được quy định làm căn cứ gốc duy nhất để suy diễn quyền hạn, quan hệ phả hệ hoặc trạng thái nghiệp vụ. |
| **RP / OP** | Registration Process / Onboarding Process | Quy trình đăng ký tài khoản (`RP`) và quy trình thẩm định gia nhập dòng họ / xác nhận hồ sơ thành viên (`OP`). |
| **EU / New EU / EEU** | End User / New End User / Existing End User | Thành viên cuối sử dụng hệ thống. `New EU` là người mới gia nhập qua RP/OP; `EEU` là thành viên đã có sẵn hồ sơ chính thức trên Cây Chính. |
| **MX** | Member X *(Người được ủy quyền không chức danh)* | Thành viên (`New EU` hoặc `EEU`) không giữ chức danh Trưởng chi/Trưởng họ nhưng nắm rõ phả liệu của một chi/cụm và được Admin cấp quyền khai báo qua `profile_edit_grants`. |
| **EP (`EP1` / `EP2`)** | Entry Point *(Điểm neo / Điểm nối vào Cây Chính)* | Thành viên đã có trên Cây Chính dùng làm gốc xuất phát. `EP1` là điểm neo do EU khai và Admin duyệt; `EP2` là điểm neo do Admin chủ động chỉ định. |
| **EP_LOCKED** | Locked Entry Point *(Khóa cứng Đời 0)* | Chế độ bắt buộc Đời 0 trên Canvas phải gắn cố định vào `EP1` hoặc `EP2`; người khai chỉ được triển khai từ trên xuống (`Đời 1..4`). |
| **UN_EP** | Unanchored Entry Point *(Nhánh riêng chưa nối)* | Nhánh phả hệ chưa xác định được mắt xích nối vào Thủy tổ/Cây Chính; lưu ở trạng thái dự bị (`PROVISIONAL` / `Dotted Box`) chờ đối chiếu và chốt `EP`. |
| **5L / Sliding Window** | 5-Line Canvas Window *(Cửa sổ nhập liệu 5 đời)* | Đơn vị thao tác trên giao diện vẽ phả hệ (`Đời 0 -> Đời 4`) giúp người lớn tuổi dễ nhìn và Cửa 1/Cửa 2 dễ duyệt từng mẻ (`batch`). |
| **ANCHORED_SUBTREE** | Anchored Subtree Expansion *(Mở rộng nhánh có điểm neo > 5L)* | Chế độ cho phép Trưởng chi hoặc người được ủy quyền (`MX`) khai báo nối tiếp nhiều cụm 5L cuốn chiếu từ một tổ tiên gốc (`EP`) đã chỉ định, không giới hạn 5 đời. |
| **UNANCHORED_5L** | Unanchored Cluster Grant *(Ủy quyền dựng cụm chưa nối)* | Quyền dựng cụm 5L chưa nối điểm neo. Mặc định `quota = 1` (cho EU thường); có thể cấp `quota = N` hoặc `NULL` (không giới hạn) cho người dựng dòng họ bị đứt đoạn nhiều cụm. |
| **Dotted Box / Solid Box** | Điểm neo giả thuyết / Điểm neo chính thức | `Dotted Box` là điểm nối do Cửa 1 đề xuất (chưa ghi sổ); `Solid Box` là điểm nối đã được Cửa 2 phê duyệt chính thức để hợp nhất vào Cây Chính. |
| **Cửa 1 / Cửa 2** | Gate 1 (Thẩm định Chi) / Gate 2 (Phê duyệt & Ghi sổ) | Hai tầng kiểm soát chất lượng: Cửa 1 do Trưởng chi/Ngành thẩm định nội bộ; Cửa 2 do Trưởng họ/Ban biên soạn chốt điểm neo và ghi sổ xuống CSDL. |
| **Source / Citation / SelectionPolicy** | Nguồn sử liệu / Trích dẫn / Chính sách chọn lọc | Các thực thể lõi của Family Tree Core Engine (`FTDI v1.0.5`): mọi quan hệ cha–con phải truy nguyên về nguồn cung cấp (kể cả người được ủy quyền `MX`). |

---

## 2. Mục đích và Lý do thay đổi (Purpose & Rationale)

### 2.1. Mục đích
Tài liệu này xác lập nguồn chân lý duy nhất (SSOT) cho kiến trúc **Quản trị Quyền hạn (Authorization), Quyền sở hữu Dữ liệu (Data Ownership), Khai báo Phả hệ Quy mô Lớn (> 5 đời & Đa cụm chưa nối) và Ràng buộc Toàn vẹn** trên toàn bộ hệ thống Gia Phả Số. Phiên bản V1.3 hợp nhất hoàn chỉnh mô hình phân quyền 4 tầng với kiến trúc lõi phả hệ và nguồn sử liệu trong `FTDI-PRACTICAL-SPEC-1.0.5`.

### 2.2. Lý do kỹ thuật và nghiệp vụ
1. **Bất cập của thuộc tính `members.role` tĩnh:** Cột `members.role` chỉ lưu được một giá trị đơn nhất, không gắn `branch_id`, không có thời hạn nhiệm kỳ (`valid_from` / `valid_to`) và không xử lý được tình huống kiêm nhiệm (ví dụ: vừa là *Trưởng chi 2* vừa là *Thủ quỹ toàn họ*).
2. **Tách bạch vai trò nền tảng và vai trò nội tộc:** `users.role` và `users.status` chỉ quản lý quyền kỹ thuật ở tầng hệ thống (`SYSTEM_ADMIN` vs `STANDARD_USER`). Toàn bộ tư cách và chức danh trong từng dòng họ (Multi-Home) được giải quyết qua `user_member_links` và `member_offices`.
3. **Giải bài toán khai báo Chi lớn (> 5 đời) và Dòng họ "lỗ chỗ" nhiều cụm chưa nối:** Thực tế nhiều dòng họ chỉ biết rõ Thủy tổ và một số cụm chi phái rời rạc ở các đời sau, hoặc người nắm rõ phả liệu của chi lại là một thành viên không giữ chức danh (`MX`). Kiến trúc V1.3 cho phép Admin ủy quyền cho Trưởng chi hoặc `MX` khai báo cuốn chiếu nhiều cụm 5L (> 5 đời) từ `EP` đã chỉ định, hoặc dựng nhiều cụm chưa nối (`quota > 1 / NULL`) trong vùng dự bị an toàn.
4. **Khớp nối người được ủy quyền (`MX`) thành Nguồn cấu thành sự thật (`Source` / `Citation`):** Theo `FTDI-PRACTICAL-SPEC-1.0.5`, bản thân người được ủy quyền (`MX`) cùng bộ phả liệu đi kèm phải được hệ thống tự động ghi nhận là một `Source` chính thức khi Cửa 2 ghi sổ vào `parentages`, phục vụ truy nguyên lịch sử và phân xử tranh chấp bằng `SelectionPolicy`.

---

## 3. Bối cảnh Nghiệp vụ (Business Context)

Hệ thống Gia Phả Số vận hành trong môi trường đa dòng họ (Multi-Tenant / Multi-Home) với **5 kịch bản nghiệp vụ trọng tâm**:

1. **Thành viên mới đăng ký cá nhân qua RP/OP (`New EU — EP_LOCKED` & `UN_EP`):**
   * Khi EU khai rõ tổ tiên (`EP1`) hoặc được Admin chỉ định điểm nối (`EP2`), hệ thống khóa cứng Đời 0 vào `EP` và giới hạn phạm vi thao tác trong các nút do chính EU tạo (`members.created_by_member_id`).
   * Nếu EU chưa rõ điểm nối (`UN_EP`), hệ thống chỉ cấp quyền dựng **1 cây 5L duy nhất** chờ thẩm định.
2. **Thành viên sẵn có trên Sổ Họ mở rộng nhánh gia đình (`EEU — ANCHORED`):**
   * `EEU` không cần qua lại RP/OP; mặc định được phép mở rộng từ hồ sơ của mình hoặc các thành viên do mình kiến tạo (`created_by_member_id = eeu.member_id`).
3. **Trưởng chi / Trưởng nhánh xây dựng phả hệ toàn chi từ `EP` chỉ định (`ANCHORED_SUBTREE`):**
   * Trưởng chi A biết rõ tổ tiên gốc của chi (`EP_Chi_A`) trên Cây Chính. Thông qua cơ chế **cửa sổ cuốn chiếu 5L** (từ `Đời 0..4` sang `Đời 4..8` sang `Đời 8..12`...), Trưởng chi được phép xây dựng toàn bộ cây của chi vượt quá 5 đời (hoặc theo trần `branches.max_generation_span`) và trình thẳng lên Cửa 2.
4. **Ủy quyền cho thành viên không chức danh (`MX`) khai báo chi hoặc các cụm đứt đoạn:**
   * Thực tế người am hiểu phả hệ nhất trong chi thường là một thành viên bình thường (`MX` — có thể là `EEU` hoặc `New EU` vừa qua RP/OP). Admin cấp grant `SUBTREE_EXPAND` (nếu đã rõ `EP` gốc của chi) hoặc `UNANCHORED_5L` với `quota > 1 / NULL` (nếu dòng họ bị đứt đoạn thành nhiều cụm rời rạc chưa nối được vào Thủy tổ).
5. **Điều hành đa miền nghiệp vụ khác (Quỹ, Từ đường, Sự kiện, Mộ phần):**
   * Các chức danh chuyên trách (`THU_QUY`, `BIEN_SOAN`, `QUAN_LY_TU_DUONG`) và các grant theo miền (`FUND_MANAGE`, `ASSET_WORSHIP_MANAGE`, `EVENT_MANAGE`) sử dụng chung một bộ máy kiểm tra quyền tập trung.

---

## 4. Phân tích Khoảng trống (Gap Analysis)

Bảng đối chiếu hiện trạng schema và quy trình hiện tại với kiến trúc mục tiêu **V1.3** (đồng bộ `FTDI-PRACTICAL-SPEC-1.0.5`):

| Khía cạnh / Thành phần | Hiện trạng trong Schema & Code | Khoảng trống (Gap) & Rủi ro | Giải pháp Chuẩn hóa trong V1.3 |
| :--- | :--- | :--- | :--- |
| **Chức danh & Vai trò** (`members.role` vs `member_offices`) | Tồn tại song song `members.role` tĩnh và bảng `member_offices` chưa có FK relations. | Không hỗ trợ đa chức danh, không gắn `branch_id`, không kiểm soát nhiệm kỳ `valid_from` / `valid_to`. | Loại bỏ `members.role` (sau 7 ngày dual-write); chuẩn hóa `member_offices` làm SSOT duy nhất kèm đầy đủ FK & index. |
| **Khai báo Chi > 5 đời** (`ANCHORED_SUBTREE`) | Luồng MFO hiện mặc định bó gọn trong 1 lượt vẽ 5L và khóa Đời 0 nếu là `New EU`. | Trưởng chi hoặc `MX` được ủy quyền không thể khai báo hết một chi dài 8–12 đời từ `EP` đã chỉ định. | Bổ sung cơ chế cuốn chiếu nhiều cụm 5L (`ANCHORED_SUBTREE`) khi có chức danh Trưởng chi hoặc grant `SUBTREE_EXPAND`. |
| **Dòng họ "lỗ chỗ" nhiều cụm** (`Multi-Cluster UN_EP`) | Chế độ `UN_EP` hiện chỉ cho phép dựng 1 cụm 5L duy nhất. | Dòng họ mới lập chỉ biết Thủy tổ và vài cụm rời rạc ở đời sau sẽ bị tắc nghẽn khi dựng khung cây. | Cho phép Admin cấp grant `UNANCHORED_5L` với `quota = N` hoặc `NULL`; mỗi cụm lưu dạng `PROVISIONAL` chờ chốt mắt xích nối. |
| **Khớp nối Nguồn sự thật** (`MX -> Source / Citation`) | FTDI có bảng `sources`, `citations`, `evidence_links` nhưng MFO Gate 2 chưa tự động nối với Grant/`MX`. | Khi ghi sổ từ ủy quyền của `MX`, hệ thống thiếu truy nguyên nguồn cung cấp để `SelectionPolicy` phân xử tranh chấp. | Tự động tạo/liên kết `Source` (`DELEGATED_INFORMANT`) từ Grant của `MX` và sinh `Citation` cho từng `Parentage` khi duyệt Cửa 2. |
| **Phạm vi sở hữu của EU** (`created_by_member_id`) | Đã có cột `created_by_member_id` trên `members` nhưng thiếu index và chưa nối vào Policy Engine. | EU có thể tìm kiếm hoặc gửi yêu cầu sửa nhầm hồ sơ thuộc chi/nhánh khác. | Thêm index `[tenant_id, created_by_member_id, deleted_at]`; khóa chặt Search, Load Tree và Gate 2 theo `AllowedScope(EU)`. |
| **Kế thừa, Grant hết hạn & Chống tự duyệt** | Chưa có quy tắc fallback khi người tạo qua đời (`is_alive = false`) hoặc xử lý grant hết hạn giữa chừng. | Hồ sơ mồ côi không người quản lý, phiếu đã nộp bị treo khi grant hết hạn, hoặc tự duyệt Cửa 2. | Bổ sung `resolveEffectiveOwner()`, giữ nguyên phiếu đã `SUBMITTED` khi grant hết hạn, áp dụng `Maker != Checker` + `audit_logs`. |

---

## 5. Kiến trúc Phân quyền & Ràng buộc 4 Tầng (SSOT Architecture)

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 1: TƯ CÁCH DÒNG HỌ (user_member_links)                                 │
│ Xác thực (user_id, tenant_id) -> member_id, status = DA_DUYET,              │
│ lấy approved_ep_member_id (điểm neo chính từ RP/OP).                        │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 2: CHỨC DANH ĐƯƠNG NHIỆM (member_offices)                              │
│ Lọc status = HIEU_LUC & valid_from <= today <= COALESCE(valid_to, 9999-12-31)│
│ • Cấp Toàn họ (branch_id = NULL): TRUONG_HO, TRUONG_TOC, THU_QUY, BIEN_SOAN │
│ • Cấp Chi/Ngành (branch_id = B): TRUONG_NGANH, TRUONG_CHI, TRUONG_BRANCH    │
│   (Mở rộng đệ quy toàn bộ chi con qua branches.parent_id / BranchTree).      │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 3: SỞ HỮU, ỦY QUYỀN ĐỘNG & NGUỒN SỬ LIỆU                               │
│ • Ownership SSOT: members.created_by_member_id = eu.member_id               │
│ • Fallback Kế thừa: creator.is_alive = false hoặc user khóa -> TRUONG_CHI   │
│ • Direct Object Assignment: assets.manager_id, events.organizer_id          │
│ • Explicit Grants: profile_edit_grants (kèm default_source_id cho MX)       │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ TẦNG 4: POLICY & CONSTRAINT ENGINE (Thực thi & Ghi sổ FTDI v1.0.5)          │
│ • Kiểm soát Tìm kiếm, Xem riêng tư, MFO 5L (Đơn lẻ / Cuốn chiếu / Đa cụm)  │
│ • Duyệt Cửa 1/2, Ghi sổ Parentages + Citations, Quỹ, Tài sản, Sự kiện       │
│ • Ghi vết bắt buộc vào audit_logs & business_process_logs                   │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 5.1. Ma trận ánh xạ Chức danh & Quyền sở hữu vào các Business Processes

| Chủ thể (`Actor`) | Nguồn xác thực SSOT | Phạm vi Dữ liệu (`Scope`) | Quyền trên Business Processes | Ràng buộc Cứng (`Constraints`) |
| :--- | :--- | :--- | :--- | :--- |
| **Trưởng họ / Trưởng tộc** | `member_offices` (`office IN [TRUONG_HO, TRUONG_TOC]`, `status = HIEU_LUC`) | Toàn bộ `tenant_id` (mọi Chi/Nhánh & toàn Cây Chính) | • **Cửa 2 MFO:** Phê duyệt cuối, chốt `Solid Box` cho `UN_EP`, ghi sổ `staging -> members & parentages`.<br>• **RP/OP:** Duyệt gia nhập, chỉ định `EP2`, cấp grants.<br>• Bổ nhiệm/thu hồi `member_offices`. | • Không ghi sổ lô `UN_EP` khi `resolvedAnchorMemberId == NULL`.<br>• `Maker != Checker` (nếu chỉ có 1 người giữ quyền Cửa 2 thì được tự duyệt nhưng bắt buộc nhập `review_note` và log `self_approved: true`). |
| **Trưởng ngành / Trưởng chi** | `member_offices` (`office IN [TRUONG_NGANH, TRUONG_CHI, TRUONG_BRANCH]`, `branch_id = B`) | Nhánh `B` và toàn bộ chi con đệ quy (duyệt RAM từ `branches.parent_id`) | • **Cửa 1 MFO:** Thẩm định khung 5L nộp vào nhánh `B`, đề xuất `Dotted Box`.<br>• Khai báo `ANCHORED_SUBTREE` (> 5L) từ `branches.origin_member_id` của nhánh `B` và gửi thẳng Cửa 2. | • Không thao tác dữ liệu ngoài cây con của `B`.<br>• Tuân thủ trần `branches.max_generation_span` nếu Trưởng họ có cấu hình. |
| **Người được ủy quyền không chức danh (`MX`)** | `profile_edit_grants` (`SUBTREE_EXPAND` hoặc `UNANCHORED_5L`, `status = HIEU_LUC`) | Nhánh/tổ tiên được chỉ định trong grant hoặc các cụm 5L theo `quota` được cấp | • Nếu có `SUBTREE_EXPAND` (kèm `EP`): Khai báo cuốn chiếu nhiều cụm 5L (> 5 đời) đi xuống từ `EP`.<br>• Nếu có `UNANCHORED_5L` (`quota > 1 / NULL`): Dựng nhiều cụm rời chờ ghép nối. | • Phiếu của `MX` bắt buộc qua Cửa 1 (Trưởng chi) rồi mới lên Cửa 2.<br>• Mỗi lần duyệt Cửa 2 tự động sinh `Citation` trỏ tới `Source` của `MX`. |
| **Thủ quỹ / Biên soạn / Quản lý từ đường** | `member_offices` (`THU_QUY`, `BIEN_SOAN`, `QUAN_LY_TU_DUONG`) hoặc `manager_id` / `organizer_id` | Toàn họ hoặc đúng `branch_id` / `asset_id` / `event_id` được giao | • `THU_QUY`: Lập/duyệt `fund_transactions`.<br>• `BIEN_SOAN`: Chuẩn hóa gia phả, `sources`, `citations`.<br>• `QUAN_LY_TU_DUONG`: Quản lý `assets`, `worships`, `graves`. | • Phân tách nhiệm vụ: `THU_QUY` không sửa cây phả hệ; `BIEN_SOAN` không duyệt chi quỹ. |
| **Thành viên thường (`New EU` & `EEU`)** | `user_member_links` + `members.created_by_member_id` | `AllowedScope(EU)` = `{eu.member_id, approved_ep_member_id}` $\cup$ `{created_by_member_id = eu.member_id}` | • Tìm kiếm & chọn thành viên trong `AllowedScope(EU)`.<br>• Lập khung MFO 5L trong phạm vi đăng ký.<br>• Cập nhật hồ sơ cá nhân và các nút do mình tạo. | • Được tạo hôn phối (`marriages`) và con từ `EP` (lưu provenance của EU trên bản ghi mới), nhưng **CẤM** sửa/xóa bản ghi gốc của `EP`.<br>• Mọi `members` mới qua Cửa 2 bắt buộc gán `created_by_member_id = eu.member_id`. |

---

## 6. Cơ chế Khai báo > 5 Đời, Đa cụm `UN_EP` và Khớp nối Nguồn sự thật

### 6.1. Hóa giải giới hạn 5L: Cơ chế Cửa sổ Cuốn chiếu (`ANCHORED_SUBTREE`)
Để vừa giữ giao diện đơn giản cho người lớn tuổi (EU), vừa cho phép Trưởng chi hoặc người được ủy quyền (`MX`) xây dựng trọn vẹn một chi dài 8–15 đời từ một tổ tiên gốc (`EP`) đã chỉ định, hệ thống tách bạch **kích thước mẻ nhập liệu** với **phạm vi chiến dịch**:
* **Kích thước 1 mẻ trình duyệt (`Batch Window = 5L`):** Mỗi phiếu MFO vẫn gói gọn tối đa 5 đời (`Đời 0 -> Đời 4`) để tối ưu hiển thị Canvas và kiểm soát chất lượng từng đợt tại Cửa 1 / Cửa 2.
* **Khai báo cuốn chiếu không giới hạn tổng số đời (`Iterative Expansion`):** Khi người khai giữ chức danh Trưởng chi của nhánh hoặc có grant `SUBTREE_EXPAND` (kèm `target_member_id = EP_Goc_Chi` hoặc `target_branch_id`), độ ưu tiên của grant này cao hơn khóa Đời 0 mặc định của `New EU`. Sau khi Đợt 1 (`Đời 0..4`) được Cửa 2 ghi sổ, người khai được phép chọn bất kỳ hậu duệ nào trong nhánh đó (ví dụ một người ở Đời 4) làm Đời 0 tiếp theo để khai tiếp `Đời 5..8`, lặp lại cho đến hết chi (hoặc chạm trần `branches.max_generation_span`).

### 6.2. Xử lý dòng họ "lỗ chỗ" nhiều cụm chưa nối (`Multi-Cluster UN_EP`)
* **Phân cấp định mức trên `profile_edit_grants` (`scope = UNANCHORED_5L`):** Với EU thường tự đăng ký nhánh lẻ, mặc định `quota = 1` (chỉ được dựng duy nhất 1 cụm 5L). Với người được Admin ủy quyền dựng cây của dòng họ bị đứt đoạn nhiều khúc (chỉ biết Thủy tổ và các cụm đời sau rời rạc), Admin cấp grant với `quota = N` hoặc `quota = NULL` (không giới hạn số cụm).
* **Cô lập an toàn trước khi chốt điểm nối (`Provisional Cluster Isolation`):** Mỗi cụm chưa nối được lưu dưới dạng một nhánh dự bị (`branches.status = PROVISIONAL`, `origin_member_id = NULL` hoặc gốc cục bộ của cụm). Các quan hệ cha–con trong cụm được Cửa 2 xác thực nội bộ nhưng chưa hợp nhất lên Cây Chính cho đến khi tìm được mắt xích nối lên Thủy tổ (`Solid Box`). Khi ghép nối thành công, hệ thống tự động chạy `GENERATION_RECOMPUTE` để tính lại số đời chuẩn cho toàn bộ cụm.

### 6.3. Người được ủy quyền (`MX`) là Nguồn cấu thành sự thật (Khớp nối `FTDI v1.0.5`)
* **Tự động khởi tạo `Source` khi cấp quyền ủy quyền:** Khi Admin tạo/duyệt `profile_edit_grants` (`scope IN ['SUBTREE_EXPAND', 'UNANCHORED_5L']`) cho `MX`, hệ thống tự động liên kết hoặc tạo mới một bản ghi trong bảng `sources` (`source_type = 'DELEGATED_INFORMANT'`, `title = 'Khai báo ủy quyền của [Tên MX] - [Tên phả liệu]'`, `created_by = mx.user_id`) và lưu ID vào cột `default_source_id` của grant.
* **Tự động sinh `Citation` & `EvidenceLink` tại MFO Gate 2:** Khi Cửa 2 phê duyệt và ghi sổ các quan hệ vào bảng `parentages` và `member_generation_assertions`, hệ thống tự động tạo một bản ghi `citations` trỏ tới `default_source_id` của `MX` (`locator = 'MFO_TICKET::<ticket_id>'`), gán vào `parentages.primary_citation_id` và tạo `evidence_links` (`relation_role = 'supports'`).
* **Trọng số ưu tiên trong `SelectionPolicy` (`FTDI Mục 4.3`):** Khi xảy ra mâu thuẫn giữa các khẳng định `ACCEPTED`, `SelectionPolicy` áp dụng thứ bậc tin cậy của nguồn:
  $$\text{CLAN\_CANONICAL\_BOOK} > \text{BRANCH\_HEAD\_ATTESTED} > \text{DELEGATED\_INFORMANT} > \text{SELF\_REPORTED}$$
  Nếu đồng hạng mà vẫn mâu thuẫn $\rightarrow$ trả về `UNRESOLVED_CONFLICT` để Hội đồng gia tộc phân xử.

---

## 7. Quy tắc Vòng đời & Xử lý Tình huống Biên (Edge-Case Governance)

### 7.1. Kế thừa quyền khi người tạo qua đời hoặc hết nhiệm kỳ (`LỖ-01` & `XÁC-01`)
* **Tính bất biến của dấu vết lịch sử:** Trường `members.created_by_member_id` mang tính lịch sử bất biến, không bao giờ bị ghi đè khi người tạo qua đời hoặc chuyển giao quyền.
* **Điều kiện kích hoạt Fallback (đã xác nhận trên Schema thực tế):** Hệ thống kiểm tra `members.is_alive == false` hoặc tài khoản `users` liên kết bị khóa/xóa (`deleted_at IS NOT NULL OR status IN ('BI_KHOA', 'BI_CAM')`). Khi đó, hàm `resolveEffectiveOwner(memberId, tenantId)` tự động chuyển quyền quản trị nhánh đó về `TRUONG_CHI` đương nhiệm của `member.branch_id` (hoặc `TRUONG_HO` nếu chi chưa có trưởng chi).
* **Chuyển giao chủ động giữa các thành viên:** Khi bậc cao niên muốn giao quyền chăm sóc nhánh cho con/cháu, thực hiện thông qua cấp bản ghi `profile_edit_grants` với `scope = SUBTREE_EXPAND` thay vì sửa `created_by_member_id`.

### 7.2. Định nghĩa chi tiết các phạm vi ủy quyền trong `profile_grant_scope` (`ĐIỂM-02`)

| Giá trị Enum | Đối tượng đích | Phạm vi hành động được phép |
| :--- | :--- | :--- |
| `PROFILE` | `target_member_id` | Chỉnh sửa thông tin nhân thân, tiểu sử, liên hệ của đúng 1 thành viên được chỉ định. |
| `BRANCH_PROFILE` | `target_branch_id` | Chỉnh sửa thông tin hành chính, mô tả và hồ sơ thành viên trong phạm vi 1 chi/nhánh. |
| `SUBTREE_EXPAND` | `target_member_id` hoặc `target_branch_id` | Cho phép Trưởng chi hoặc `MX` sửa và mở rộng cuốn chiếu nhiều cụm 5L (> 5 đời) đi xuống từ tổ tiên gốc (`EP`) / nhánh được ủy quyền. |
| `UNANCHORED_5L` | `tenant_id` (`grantee_member_id`) | Cấp phép dựng cụm phả hệ 5 đời chưa nối điểm neo (`UN_EP`). Hỗ trợ `quota = 1` (EU thường) hoặc `quota = N / NULL` (dòng họ đứt đoạn nhiều cụm). |
| `FUND_MANAGE` | `target_branch_id` (hoặc toàn họ) | Lập và quản lý phiếu thu/chi quỹ (`fund_transactions`) trong phạm vi được cấp. |
| `ASSET_WORSHIP_MANAGE` | `target_branch_id` | Quản lý danh mục tài sản, nhà thờ họ, từ đường và mộ phần (`assets`, `worships`, `graves`). |
| `EVENT_MANAGE` | `target_branch_id` | Tổ chức, cập nhật lịch giỗ chạp, họp họ và sự kiện (`events`). |

### 7.3. Xử lý khi Grant hết hạn giữa chừng & Kiểm toán quyền hạn (`LỖ-03` & `LỖ-05`)
* **Grant hết hạn hoặc bị thu hồi giữa chừng:** Nếu phiếu đang ở `DRAFT` / `FAMILY_TREE_DRAFT` $\rightarrow$ khóa nút Lưu và Nộp. Nếu phiếu đã ở `SUBMITTED` / `UNDER_REVIEW` $\rightarrow$ giữ nguyên trong hàng đợi để Cửa 1/Cửa 2 hoàn tất thẩm định. Nếu phiếu bị trả về `NEEDS_REVISION` $\rightarrow$ yêu cầu cấp grant mới để chỉnh sửa.
* **Kiểm toán thay đổi quyền hạn:** Tận dụng trực tiếp `audit_logs` và `business_process_logs` sẵn có trong `schema.prisma`; mọi thao tác bổ nhiệm/thu hồi `member_offices` hoặc cấp/thu hồi `profile_edit_grants` bắt buộc ghi log kèm `correlation_id`.

---

## 8. Đặc tả Thay đổi Cơ sở Dữ liệu (`prisma/schema.prisma`)

Đoạn mã Prisma Schema hoàn chỉnh dưới đây tích hợp đầy đủ mô hình phân quyền 4 tầng, cột `default_source_id` nối với bảng `sources` (`FTDI v1.0.5`) và chỉ mục tối ưu:

```prisma
// ============================================================================
// 1. MODEL members: Bỏ cột `role`, giữ `created_by_member_id` làm SSOT sở hữu
// ============================================================================
model members {
  id                   String                 @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  is_clan              Boolean?               @default(true)
  branch_id            String?                @db.VarChar(36)
  full_name            String                 @db.VarChar(255)
  gender               members_gender
  is_alive             Boolean?               @default(true) // Đã xác nhận tồn tại (XÁC-01)
  generation           Int?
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

  @@index([tenant_id, created_by_member_id, deleted_at], map: "idx_members_tenant_creator_member")
  @@map("members")
}

// ============================================================================
// 2. MODEL user_member_links: Bổ sung điểm neo đăng ký approved_ep_member_id
// ============================================================================
model user_member_links {
  id                    String                  @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  user_id               String                  @db.VarChar(36)
  tenant_id             String                  @db.VarChar(36)
  member_id             String                  @db.VarChar(36)
  approved_ep_member_id String?                 @db.VarChar(36) // Điểm neo EP1/EP2 được duyệt từ RP/OP
  status                user_member_link_status @default(CHO_DUYET)
  metadata              Json?                   @default("{}") // Đã xác nhận (XÁC-02); lưu secondary_ep_member_ids nếu có

  approved_ep_member    members?                @relation("UmlApprovedEpMember", fields: [approved_ep_member_id], references: [id], onDelete: SetNull)

  @@index([tenant_id, approved_ep_member_id], map: "idx_uml_tenant_approved_ep")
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
// 4. MODEL profile_edit_grants: Ủy quyền đa miền + Nối nguồn sử liệu (FTDI)
// ============================================================================
model profile_edit_grants {
  id                String               @id @default(dbgenerated("(gen_random_uuid())::text")) @db.VarChar(36)
  tenant_id         String               @db.VarChar(36)
  target_member_id  String?              @db.VarChar(36)
  target_branch_id  String?              @db.VarChar(36)
  grantor_member_id String?              @db.VarChar(36)
  grantee_member_id String?              @db.VarChar(36)
  grantee_user_id   String?              @db.VarChar(36)
  default_source_id String?              @db.VarChar(36) // Nguồn sử liệu đại diện cho người được ủy quyền MX
  scope             profile_grant_scope  @default(PROFILE)
  status            profile_grant_status @default(CHO_DUYET)
  quota             Int?                 @default(1) // NULL = không giới hạn số cụm/đợt (dòng họ đứt đoạn)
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
  defaultSource     sources?             @relation("GrantDefaultSource", fields: [default_source_id], references: [id], onDelete: SetNull, map: "fk_peg_default_source")

  @@index([tenant_id, grantee_member_id, status], map: "idx_peg_tenant_grantee_member")
  @@index([tenant_id, grantee_user_id, status], map: "idx_peg_tenant_grantee_user")
  @@index([target_member_id], map: "idx_peg_target_member")
  @@index([target_branch_id], map: "idx_peg_target_branch")
  @@index([default_source_id], map: "idx_peg_default_source")
  @@map("profile_edit_grants")
}

// ============================================================================
// 5. ENUMS MỞ RỘNG (Loại bỏ `members_roles`)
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

## 9. Ví dụ Minh họa Thực tế (End-to-End Scenarios)

### Ví dụ 1: `New EU` đăng ký qua RP/OP với điểm nối `EP1` (Khóa Đời 0 & Giới hạn phạm vi)
* **Bối cảnh:** Bác Nguyễn Văn A (`M_A`) đăng ký vào Họ Nguyễn, khai cha là cụ Nguyễn Văn B (`M_B` — đã có trên Sổ Họ, `M_B.created_by_member_id = M_ADMIN`). Admin duyệt RP/OP: `user_member_links.approved_ep_member_id = M_B`.
* **Hành vi hệ thống:**
  1. Canvas 5L khóa cứng Đời 0 vào `M_B` (`EP_LOCKED`).
  2. Bác A được phép bổ sung mẹ (hôn phối của `M_B`) và anh chị em ruột đi xuống từ `M_B` (các bản ghi mới ghi `created_by_member_id = M_A`), nhưng bị khóa nút Sửa/Xóa thông tin gốc của cụ `M_B`.
  3. Các chú/bác khác của `M_B` do chi khác nhập hiển thị ở chế độ Chỉ xem (`readOnly`).

### Ví dụ 2: Thành viên không chức danh (`MX`) được ủy quyền khai báo trọn Chi 2 dài 9 đời (> 5L)
* **Bối cảnh:** Anh Trần Văn X (`MX` — là thành viên bình thường của Chi 2, có thể là `EEU` hoặc `New EU` vừa qua RP/OP) giữ cuốn gia phả cổ của Chi 2 gồm 9 đời bắt đầu từ cụ Tổ Chi 2 (`EP_Chi2` đã có trên Cây Chính). Trưởng họ cấp cho `MX` bản ghi `profile_edit_grants`: `scope = SUBTREE_EXPAND`, `target_member_id = EP_Chi2`, `status = HIEU_LUC`.
* **Hành vi hệ thống:**
  1. Hệ thống tự động tạo `Source` `'Khai báo ủy quyền của Trần Văn X - Gia phả Chi 2'` (`DELEGATED_INFORMANT`) gắn vào `default_source_id`.
  2. **Đợt 1:** `MX` chọn `EP_Chi2` làm Đời 0, dựng `Đời 1..4`, gửi qua Cửa 1 (Trưởng chi 2 thẩm định) $\rightarrow$ Cửa 2 ghi sổ vào `members` và `parentages` kèm `Citation` trỏ tới `Source` của `MX`.
  3. **Đợt 2 & 3:** `MX` mở lại Canvas, chọn tiếp hậu duệ ở Đời 4 làm Đời 0 mới để dựng `Đời 5..8`, rồi `Đời 8..9` cho đến hết toàn bộ 9 đời của Chi 2.

### Ví dụ 3: Dòng họ mới lập bị đứt đoạn ("lỗ chỗ") — Ủy quyền dựng nhiều cụm chưa nối (`Multi-Cluster UN_EP`)
* **Bối cảnh:** Họ Phạm mới khởi tạo chỉ biết Thủy tổ (Đời 1) và 3 cụm con cháu rời rạc ở Đời 5–7, Đời 8–10 và Đời 9–12 (chưa rõ mắt xích nối ở Đời 2–4). Trưởng họ cấp cho anh Phạm Văn Y grant `scope = UNANCHORED_5L`, `quota = NULL` (không giới hạn số cụm).
* **Hành vi hệ thống:**
  1. Anh Y lần lượt dựng 3 cụm 5L độc lập; mỗi cụm được lưu dưới dạng nhánh dự bị `PROVISIONAL` (`Dotted Box`) và ghi nhận `Source` của anh Y.
  2. Các cụm này chưa hiển thị trên Cây Chính cho đến khi tìm được mắt xích nối lên Thủy tổ; khi Cửa 2 chốt `Solid Box`, hệ thống tự động chạy `GENERATION_RECOMPUTE` để đồng bộ số đời toàn họ.

### Ví dụ 4: Kế thừa quyền khi người tạo qua đời & Kiểm soát chéo giữa Trưởng chi và Thủ quỹ
* **Bối cảnh:** Cụ Lê Văn K (người lập hồ sơ nhánh Chi 3) qua đời (`is_alive = false`). Ông Lê Văn Y giữ chức danh `TRUONG_CHI` của Chi 3 (`branch_id = B_CHI3`); bà Lê Thị Z giữ chức danh `THU_QUY` toàn họ (`branch_id = NULL`).
* **Hành vi hệ thống:**
  1. Hàm `resolveEffectiveOwner()` tự động chuyển quyền quản trị các bản ghi do cụ K tạo trước đây sang cho Trưởng chi Lê Văn Y.
  2. Ông Y duyệt Cửa 1 cho Chi 3 nhưng bị khóa nút Tạo phiếu chi ở phân hệ Quỹ; ngược lại bà Z duyệt giao dịch Quỹ nhưng không can thiệp vào cây phả hệ.

---

## 10. Kế hoạch Chuyển đổi Dữ liệu 6 Bước An toàn (Zero-Downtime Migration)

| Bước | Nội dung Thực thi | Quy tắc Xử lý Biên & Kiểm chứng | Cơ chế Rollback |
| :--- | :--- | :--- | :--- |
| **Bước 0** *(Backup)* | Sao lưu toàn bộ dữ liệu các bảng `members`, `user_member_links`, `member_offices`, `profile_edit_grants`, `sources`. | Lưu bản snapshot trước khi chạy bất kỳ lệnh DDL/DML nào. | Khôi phục trực tiếp từ bản snapshot. |
| **Bước 1** *(Schema Additive)* | Chạy Prisma migration thêm FK relations, mở rộng enums, thêm cột `approved_ep_member_id`, `default_source_id`, `quota`, `used_count` và index mới. | Giữ nguyên cột `members.role` trong giai đoạn này để hệ thống cũ vẫn đọc bình thường. | Chạy migration revert các cột/index mới thêm. |
| **Bước 2** *(Backfill SSOT)* | Chạy script backfill từ `members.role != 'THANH_VIEN'` sang `member_offices` và đồng bộ `approved_ep_member_id` từ `onboarding_cases`. | Nếu member có `role != THANH_VIEN` nhưng `branch_id IS NULL`, tạo bản ghi `member_offices` với `branch_id = NULL` (cấp toàn họ). Ghi log vào `audit_logs`. | Xóa các bản ghi `member_offices` có ghi chú `BACKFILL_V1.3`. |
| **Bước 3** *(Dual-Write & Source Link)* | Triển khai `AuthorityScopeService` ở Backend; ghi đồng thời `member_offices` + `members.role` và tự động tạo `Source` khi cấp grant cho `MX`. | Đảm bảo 100% dữ liệu mới phát sinh đồng bộ giữa cấu trúc cũ, mới và bảng `sources`/`citations`. | Tắt cờ bật Dual-Write qua biến môi trường. |
| **Bước 4** *(Verify & Audit)* | Chạy script đối soát 100% bản ghi giữa `members.role` và `member_offices` đang `HIEU_LUC`; kiểm tra liên kết `Citation` từ MFO Gate 2. | Xác nhận không còn sai lệch phạm vi giữa Cửa 1, Cửa 2 và trang tìm kiếm EU. | Sửa lệch dữ liệu bằng script đối soát. |
| **Bước 5 & 6** *(Switch & Drop)* | Chuyển hoàn toàn luồng đọc sang `member_offices` (có fallback tạm trong 7 ngày), sau 7 ngày ổn định chạy migration drop cột `members.role` và enum `members_roles`. | Theo dõi log lỗi phân quyền trong 7 ngày vận hành thực tế trước khi xóa cột cũ. | Đảo ngược cờ đọc về `members.role` (trong 7 ngày đầu). |
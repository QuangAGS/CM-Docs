# HỆ THỐNG GIA PHẢ SỐ TRỰC TUYẾN — MYCLAN.COM.VN
**MÃ TÀI LIỆU:** `NOP-AMEND-003`  |  **PHIÊN BẢN:** `v3.1.6-FINAL`  |  **NGÀY CẬP NHẬT:** `22/12/2026 (+07:00)`

## PHỤ LỤC ĐIỀU CHỈNH KIẾN TRÚC & QUY TRÌNH NEW ONBOARDING PROCESS (NOP)
**Trọng tâm:** Chuẩn hóa Vòng lặp `NEEDS_REVISION` Đa vòng (`72h` kèm mốc `DateTime`), Lịch sử Bút phê ↔ Giải trình 1-1 trên DB (`revision_history[]`), Tối ưu UX `/onboarding/nop` (Gộp 2 khung & Mặc định đóng Card), Thông báo cho Admin khi Guest nộp lại, và Trang Kết nối Trước với `CLAN_ADMIN` (`/onboarding/connect`).

> **Phạm vi kế thừa:** Nối tiếp bộ tài liệu đóng băng `v3.1.0-FINAL-FROZEN` (`NOP-BPA-001`, `NOP-DA-001`, `NOP-UXD-001`, `NOP-IP-001`), `NOP-AMEND-001` (`v3.1.3`), `NOP-AMEND-002` (`v3.1.4`) và `NOP_Amendment_DEDUP-Final` (`v1.5`).  
> **Nguyên tắc bất biến:** Giữ nguyên mô hình 3 nhánh đầu vào & `PR3-Gate`, `SPAF v2.0-NOP`, `INV-NOP-06` (Single SPAF), `INV-NOP-07` (Zero Guest DB Search), chuẩn Elder-First (`>= 17px`, cấm Toast tự tắt) và QX Guard (`Q1–Q4`).

---

## 1. Bối cảnh & 4 Vấn đề Từ Smoke Test Thực tế
1. **Lệch SLA thời hạn bổ sung:** Tài liệu `NOP-IP-001` (`UAT-10`) ghi `Vòng N<=3 / 7 ngày`, trong khi vận hành thực tế chốt **`72 giờ`** kể từ lúc Admin trả `NEEDS_REVISION`.
2. **Đứt gãy dữ liệu vòng lặp `Sửa ↔ Trình ↔ Phê duyệt`:** Khi Guest sửa & gửi lại hồ sơ `NEEDS_REVISION`, Admin tại `/admin/approval` không nhận được bản `registration_profile` mới nhất cùng giải trình từng mục nhỏ, và không có lịch sử bút phê qua các vòng.
3. **Thiếu quy tắc bắt buộc phản hồi 1-1:** Guest có thể sửa âm thầm mà không giải trình cho từng bút phê cụ thể của Ban Quản trị.
4. **Trải nghiệm `/onboarding/nop` & hỗ trợ ban đầu cho Guest:** Hai khung đầu trang chồng nhau gây rối; toàn bộ Card mở sẵn khiến màn hình dài; chưa có kênh kết nối Zalo/Telegram/WhatsApp qua QR với `CLAN_ADMIN` trước khi khai.

---

## 2. Bảng Ánh xạ Điều chỉnh (`DELTA-10` đến `DELTA-14`)

| Mã Điều chỉnh | Tài liệu gốc chịu tác động | Quy định cũ | Quy định điều chỉnh (`NOP-AMEND-003 v3.1.6`) |
|---|---|---|---|
| **DELTA-10** (SLA `72h`, Lazy Check `SOFT_REJECTED` & Làm mới hồ sơ) | `NOP-IP-001` (`UAT-10`), `NOP-BPA-001` | `NEEDS_REVISION` ghi `Vòng N<=3 / 7 ngày`; chưa rõ ai chuyển `SOFT_REJECTED` khi quá hạn. | • Mỗi lần Admin trả `NEEDS_REVISION`, hệ thống đặt mốc **`revision_deadline_at = now() + 72h`** (ISO 8601 UTC).<br>• **Lazy check khi mở trang / gọi API nộp lại:** Khi Guest mở `/onboarding/nop` (hoặc gọi API nộp lại) sau thời điểm `revision_deadline_at`, hệ thống tự động chuyển trạng thái hồ sơ sang **`SOFT_REJECTED`** (không phụ thuộc cron job). Guest có thể liên hệ Admin để được **`REOPEN`** lại.<br>• Mỗi lần Guest bấm **Lưu & Nộp hồ sơ**, Backend **bắt buộc cập nhật mới 100%** `onboarding_cases.metadata.registration_profile`. |
| **DELTA-11** (`revision_history[]` kèm `DateTime` & Quy tắc vòng độc lập) | `NOP-DA-001` (`SPAF v2.0-NOP`) | Chỉ lưu `review_note` và `revision_section_notes` dạng phẳng, bị ghi đè mất lịch sử qua các vòng. | • Bổ sung mảng **`revision_history[]`** trong `onboarding_cases.metadata` (`Json`), mỗi vòng lưu đủ mốc `DateTime` chuẩn ISO 8601 (`admin_reviewed_at`, `guest_submitted_at`, `created_at`) cho cả chiều **Admin hỏi ↔ Guest đáp**.<br>• **Quy tắc vòng độc lập:** Mỗi vòng `NEEDS_REVISION` là hoàn toàn độc lập — không tự động kế thừa giải trình từ vòng trước. Guest **bắt buộc giải trình lại** cho từng mục có bút phê trong vòng hiện tại.<br>• **Giới hạn hiển thị UI:** Trên `/admin/approval`, mặc định chỉ render **5 vòng gần nhất** (các vòng cũ hơn vẫn lưu nguyên trong DB và có nút *Xem thêm* nếu cần). |
| **DELTA-12** (UX `/onboarding/nop` & Phương án B nâng cấp) | `NOP-UXD-001`, `FtbdAccordionBoard.jsx` | Hiển thị 2 khung đầu trang chồng nhau; mặc định mở toàn bộ Card; không bắt buộc giải trình 1-1. | • **Gộp 2 khung đầu trang** thành **1 khung vàng duy nhất** khi `NEEDS_REVISION` (có nút `Nghe hướng dẫn` & chip nhảy tới mục lỗi).<br>• **Mặc định ĐÓNG** toàn bộ Card `Mục I–IV` và thẻ `III.1–III.5` khi tải trang.<br>• **Hành vi chip nhảy:** Khi bấm chip, hệ thống **mở Card tương ứng (nếu đang đóng) rồi mới cuộn** tới vị trí Card đó.<br>• **Bắt buộc giải trình 1-1:** Mọi mục có bút phê từ Ban Quản trị đều bắt buộc Guest nhập phản hồi giải trình ngay trong Card đó mới mở khóa nút `Lưu & Nộp hồ sơ`. |
| **DELTA-13** (Trang Kết nối `CLAN_ADMIN` `/onboarding/connect`) | `NOP-BPA-001`, `NOP-UXD-001` | Chưa có kênh kết nối QR Zalo/Telegram/WhatsApp giữa Guest và `CLAN_ADMIN` trước khi khai. | • Bổ sung trang tùy chọn **`/onboarding/connect`** (không bắt buộc, không chặn luồng NOP). Tái sử dụng 100% schema sẵn có: **`tenant_social_spaces`**, **`members.social_profiles`** (`is_contact_public = true`), và **`users.temp_social_profiles`**.<br>• **Fallback khi chưa cấu hình:** Nếu dòng họ chưa có `tenant_social_spaces` hoặc `CLAN_ADMIN` công khai, hiển thị thông báo rõ ràng: *"Dòng họ này chưa cấu hình kênh liên hệ. Bạn có thể tiếp tục khai hồ sơ hoặc liên hệ qua email hỗ trợ."* |
| **DELTA-14** (Thông báo Admin khi Guest nộp lại) | `NOP-BPA-001`, `notifications` | Chưa quy định gửi thông báo cho Admin khi Guest hoàn tất giải trình và nộp lại hồ sơ. | Khi Guest nộp lại hồ sơ từ trạng thái `NEEDS_REVISION` sang `SUBMITTED` / `CHO_DUYET`, Backend **tự động gửi thông báo (in-app và/hoặc email nếu kênh đã bật)** tới toàn bộ `CLAN_ADMIN` của tenant để biết và duyệt lại kịp thời. |

---

## 3. Đặc tả Cấu trúc Dữ liệu `onboarding_cases.metadata` (`DELTA-11`)

```json
{
  "registration_profile": { "...bản MỚI NHẤT sau mỗi lần Guest trình..." },
  "revision_section_notes": { "...bút phê vòng hiện tại..." },
  "guest_section_replies": { "...giải trình vòng hiện tại (reset mỗi vòng mới)..." },
  "revision_deadline_at": "2026-12-25T05:00:00.000Z",
  "revision_history": [
    {
      "round": 1,
      "created_at": "2026-12-22T05:00:00.000Z",
      "admin_reviewed_at": "2026-12-22T05:00:00.000Z",
      "admin_id": "user-admin-01",
      "admin_overall_note": "Kiểm tra lại ngày sinh, ngày mất của Đỗ Trọng Nghê.",
      "admin_section_notes": {
        "Mục III": "Năm mất 1941 nhỏ hơn năm sinh 1958."
      },
      "guest_submitted_at": "2026-12-22T07:15:30.000Z",
      "guest_overall_reply": "Tôi đã đối chiếu lại gia phả và sửa lại đầy đủ.",
      "guest_section_replies": {
        "MUC_3": "Đã sửa lại năm sinh 1941, năm mất 1958."
      }
    }
  ]
}
```

### Quy tắc hiển thị trên `/admin/approval`
* Luôn đọc `registration_profile` **mới nhất** từ DB.
* Hiển thị Card **`Lịch sử Bút phê & Giải trình`** dạng timeline, **mặc định chỉ render 5 vòng gần nhất**, thấy rõ từng cặp **Admin hỏi (`admin_reviewed_at`) ↔ Guest đáp (`guest_submitted_at`)**.

---

## 4. Đặc tả Trang Kết nối `/onboarding/connect` (`DELTA-13`)
* **2 cửa vào linh hoạt:**
  1. Từ trang Login (`/auth`): nút **`Kết nối Ban Quản trị dòng họ (Hỗ trợ trước khi khai)`**.
  2. Từ thanh Header của `/onboarding/nop`: nút **`Hỗ trợ / Liên hệ BQT`**.
* **Nguồn dữ liệu SSOT (không cần migration bảng mới):**
  * `tenant_social_spaces`: Hiển thị nhóm Zalo, Telegram, WhatsApp, Facebook (nút `Mở liên kết` / `Lưu ảnh QR` / `Sao chép link`).
  * `members` (`is_contact_public = true` của `CLAN_ADMIN`): Tên, vai trò, SĐT (`Gọi ngay`) và `social_profiles`.
* **Fallback bắt buộc:** Nếu chưa có kênh liên hệ nào được cấu hình, hiển thị thông báo: *"Dòng họ này chưa cấu hình kênh liên hệ. Bạn có thể tiếp tục khai hồ sơ hoặc liên hệ qua email hỗ trợ."*
* **Nút tiếp tục ở đáy trang:** **`Tôi đã sẵn sàng — Bắt đầu khai hồ sơ (/onboarding/nop)`**.

---

## 5. Bộ Tiêu chí Nghiệm thu (`AC-AMEND-11` đến `AC-AMEND-17`)

| Mã Kiểm thử | Kịch bản Kiểm thử | Kết quả Mong đợi |
|---|---|---|
| **AC-AMEND-11** | Admin trả `NEEDS_REVISION` lần 1 | Tự động tạo `round: 1` trong `revision_history[]` kèm `admin_reviewed_at`, reset `guest_section_replies` và đặt `revision_deadline_at = now() + 72h`. |
| **AC-AMEND-12** | Guest mở `/onboarding/nop` quá hạn `72h` | Hệ thống tự động chuyển hồ sơ sang `SOFT_REJECTED`, khóa nút nộp lại và hướng dẫn liên hệ Admin để `REOPEN`. |
| **AC-AMEND-13** | Guest bấm chip mục lỗi trong khung vàng trên `/onboarding/nop` | Hệ thống **mở Card tương ứng (nếu đang đóng) rồi cuộn** thẳng tới vị trí Card đó. |
| **AC-AMEND-14** | Admin trả `NEEDS_REVISION` lần 2 | Vòng 2 độc lập hoàn toàn (không kế thừa giải trình vòng 1); nút `Lưu & Nộp hồ sơ` bị khóa nếu thiếu giải trình của vòng hiện tại. |
| **AC-AMEND-15** | Guest nhập đủ giải trình và bấm `Lưu & Nộp hồ sơ` | Backend cập nhật mới `registration_profile`, ghi `guest_section_replies` + `guest_submitted_at` vào đúng `round` đang mở trong `revision_history[]` và **gửi thông báo (in-app/email) cho `CLAN_ADMIN`**. |
| **AC-AMEND-16** | Hồ sơ có `> 5` vòng lịch sử | `/admin/approval` mặc định chỉ hiển thị 5 vòng gần nhất; các vòng cũ vẫn được lưu nguyên trong DB. |
| **AC-AMEND-17** | Guest mở `/onboarding/connect` với dòng họ chưa cấu hình `tenant_social_spaces` | Hiển thị thông báo fallback rõ ràng và giữ nguyên nút tiếp tục sang `/onboarding/nop`. |
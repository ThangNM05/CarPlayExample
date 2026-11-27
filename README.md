# CarPlayExp — video từ iPhone khi đỗ xe

Demo dùng `AVPlayer` phát MP4 có hình và âm thanh từ iPhone, hỗ trợ chọn màn hình xe bằng AirPlay video. Hai presentation iPhone và CarPlay dùng chung `AppDependencies.shared`, Repository, Service, Playback Manager và hàng đợi.

## AirPlay trên iPhone — không cần quyền CarPlay

Chọn scheme **AirPlay (iPhone)** để cài và test video/AirPlay trước khi Apple cấp quyền CarPlay.

- Run / Analyze / Test dùng **AirPlayDebug**; Profile / Archive dùng **AirPlayRelease**.
- Hai configuration này dùng file entitlement rỗng `Configuration/AirPlay.entitlements` và `Configuration/AirPlay-Info.plist`, chỉ đăng ký Scene iPhone.
- App có tên **CarPlayExp AirPlay**, Bundle ID **com.test.app.new.app.airplay**, để cài song song với bản CarPlay. Có thể đổi Bundle ID trong cả hai configuration AirPlay nếu Team yêu cầu.
- Automatic Signing, kế thừa Team hiện tại. Vẫn cần signing thông thường cho iPhone, nhưng không yêu cầu quyền CarPlay Audio/Video.
- Deployment target hiện tại: **iOS 26.2**.

### Cài và test

1. Chọn scheme **AirPlay (iPhone)** trong Xcode.
2. Chọn iPhone thật làm destination. Tại Signing & Capabilities chọn đúng Team cho configuration **AirPlayDebug**; bật Developer Mode trên iPhone nếu được yêu cầu.
3. Run, mở **CarPlayExp AirPlay**, chọn một video.
4. Chạm biểu tượng AirPlay trên màn hình phát, chọn màn hình xe hỗ trợ AirPlay video hoặc đích video khác để kiểm tra truyền hình ảnh.
5. Khi dùng CarPlay Simulator kết nối iPhone thật, cần bản Simulator hỗ trợ AirPlay Video và cấu hình cho phép video. Cửa sổ External Displays của iOS Simulator không thay thế môi trường này. Chưa xác nhận đích video xe/Simulator trên phần cứng thực tế.

App AirPlay không xuất hiện như app native trong CarPlay Home Screen. Luồng danh mục trên màn hình xe vẫn thuộc scheme **CarPlayExp** (audio) hoặc **CarPlay Video (iOS 27)** (native video), với entitlement tương ứng.

## CarPlay video native — iOS 27

Đã thêm scheme **CarPlay Video (iOS 27)**, build configuration **CarPlayVideo**. Mở Xcode project và chọn scheme này để build phần native. Scheme **CarPlayExp** tiếp tục dùng audio templates trên SDK cũ.

### Chuẩn bị

- Xcode / iOS SDK 27 hoặc mới hơn và iPhone thật chạy iOS 27 trở lên.
- CarPlay Simulator phù hợp từ **Additional Tools for Xcode**, hoặc trong Device Hub của Xcode 27. Đây là app Simulator kết nối iPhone thật qua USB, khác cửa sổ External Displays của iOS Simulator 26.x.
- App ID / provisioning profile được Apple cấp **CarPlay Video** (`com.apple.developer.carplay-video`). Chọn Team, Bundle ID và profile khớp trong cấu hình **CarPlayVideo**; có thể cần manual signing tùy profile của Team.
- Scheme native dùng `Configuration/CarPlayVideo.entitlements`, chỉ có entitlement video theo tài liệu entitlement hiện tại. Không ghép entitlement audio vào file này.

### Test

1. Chọn scheme **CarPlay Video (iOS 27)**, build destination là iPhone thật iOS 27 kết nối USB; build và Run.
2. Mở CarPlay Simulator cho iPhone đó. Chọn cấu hình xe **hỗ trợ video playback** và cho phép hiển thị video. Tên các tùy chọn phụ thuộc bản Additional Tools; không có công tắc P-gear trong app.
3. Mở **CarPlayExp → Khám phá → Thư giãn → Bình minh** trên CarPlay.
4. Khi hệ thống cho phép, CarPlay tự mở **system video player**. Kiểm tra hình chuyển động, đồng hồ, âm thanh và pause/resume/seek.
5. Quay về danh sách: tiến độ cập nhật từ cùng AVPlayer. Chọn video khác; sau 12 giây video tự chuyển trong queue.
6. Trong Simulator, đổi điều kiện để video không được phép hiển thị: kiểm tra hệ thống chuyển sang audio-only mà không tạo player thứ hai hoặc khởi động lại video. `supportsVideoPlayback` chỉ mô tả khả năng của session, không phải trạng thái đỗ hiện thời; không dùng nó làm cảm biến P-gear.
7. Ngắt/kết nối lại Simulator: các row binding, Combine subscription và session delegate của CarPlay được dọn; Playback Manager vẫn dùng chung với iPhone.

### Cách tích hợp

- `CarPlayVideoPresentation` gắn `CPPlaybackConfiguration` vào từng `CPListItem`, đặt presentation `.video` khi session hỗ trợ, `.audio` khi không hỗ trợ.
- `playbackAction: .none` để callback hàng và Playback Manager là nơi duy nhất bắt đầu phát; CarPlay đảm nhiệm presentation tự động. Không yêu cầu hệ thống gửi thêm play/pause gây thao tác hai lần.
- Các configuration được tạo lại khi playback metadata thay đổi vì property được copy vào row. Binding giữ weak reference tới row để không giữ các màn hình đã pop.
- Native selection không push `CPNowPlayingTemplate` thủ công. Hệ thống chọn video player / audio-only Now Playing và kiểm soát việc cho phép hình ảnh.
- `AVPlayer` cho phép external playback; audio session và `AVInitialRouteSharingPolicy` dùng `LongFormVideo`; metadata và remote commands tiếp tục từ Playback Manager.
- `CARPLAY_VIDEO_NATIVE` chỉ bật trong configuration **CarPlayVideo**, nên SDK 26.2 không phải phân giải symbol mới. Cả runtime native và deployment target của configuration được giới hạn từ iOS 27.

### Trạng thái kiểm tra

Máy triển khai chỉ có **Xcode 26.3 / SDK 26.2**. Có thể kiểm tra build scheme cũ và cú pháp Swift của nhánh native, nhưng **chưa type-check/link hoặc chạy nhánh native với SDK/iOS 27**. Không coi bản build scheme cũ là bằng chứng nhánh native đã hoạt động. Chọn scheme native trên SDK cũ sẽ báo lỗi hướng dẫn dùng SDK 27 trước khi compile.

Tham khảo: [Playback configuration](https://developer.apple.com/documentation/carplay/cpplaybackconfiguration), [supportsVideoPlayback](https://developer.apple.com/documentation/carplay/cpsessionconfiguration/supportsvideoplayback), [giải thích hành vi video từ Apple](https://developer.apple.com/forums/thread/831710), [CarPlay Video entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.carplay-video), [test với iPhone thật và Simulator](https://developer.apple.com/documentation/carplay/testing-your-app-in-carplay-simulator).

## Demo trên iPhone + xe hỗ trợ AirPlay video

1. Mở `CarPlayExp.xcodeproj`, chọn target CarPlayExp, thiết lập Signing Team và Bundle ID của bạn.
2. Để app xuất hiện trong CarPlay, App ID và provisioning profile phải được Apple cấp quyền `com.apple.developer.carplay-audio` đang khai báo trong project. AirPlay từ màn hình iPhone là luồng phát hình ảnh riêng; entitlement audio chỉ phục vụ duyệt nội dung/điều khiển bằng template hiện tại.
3. Build và chạy trên iPhone, kết nối với xe theo hướng dẫn AirPlay video của nhà sản xuất, để xe ở trạng thái đỗ.
4. Trên iPhone chọn Bình minh / Chiều yên / Lên đường. Màn hình phát video tự mở.
5. Chạm nút AirPlay ở góc trên bên trái hoặc trong bộ điều khiển video, chọn màn hình xe. Route picker ưu tiên thiết bị hỗ trợ video. Khi AVPlayer bật external playback, app báo “Đang phát trên màn hình ngoài”. Đây là trạng thái external playback của AVPlayer, không phải xác nhận cảm biến vị trí P của xe.
6. Kiểm tra hình chuyển động, đồng hồ và âm thanh trên xe; thử pause, resume, bài trước / tiếp. Video tự chuyển sau 12 giây.
7. Có thể mở lại player bằng tên video trên thanh phát ở cuối màn hình iPhone. Đóng màn hình player không dừng phát.
8. Khi ngắt AirPlay, kiểm tra quay về phát trên iPhone. Khi mất route âm thanh, app tạm dừng. Ngắt CarPlay sẽ dọn interface controller và Now Playing observer; player dùng chung vẫn được giữ, không tự gọi stop.

Xe phải cung cấp **AirPlay video**, không chỉ CarPlay hoặc AirPlay audio. App không tự chọn đích AirPlay và không tự suy đoán trạng thái đỗ xe. Xe và hệ thống quyết định khi nào hình ảnh được phép hiển thị. Simulator không xác nhận được khả năng phát hình trên xe thật.

## Luồng CarPlay template

Kết nối → iOS tạo `CPTemplateApplicationScene` → `CarPlaySceneDelegate.didConnect` → `CarPlayManager` tạo `CPTabBarTemplate` → `CPInterfaceController.setRootTemplate`.

- Khám phá → Danh mục → Nội dung → `CPNowPlayingTemplate.shared`.
- Thư viện → Tất cả nội dung → Đang phát.
- Danh sách phát trên Now Playing dùng cùng queue của Playback Manager.
- Metadata lấy từ `MPNowPlayingInfoCenter`; thao tác hệ thống dùng `MPRemoteCommandCenter`.
- CarPlay trên SDK hiện tại hiển thị template danh sách/Now Playing. Hình video từ iPhone được truyền qua route AirPlay video mà người dùng chọn, không phải một UIView nhúng vào template.

## Phạm vi SDK

Scheme CarPlayExp build trên SDK 26.2 với AVPlayer + AVKit + AirPlay video và CarPlay audio templates. Scheme CarPlay Video (iOS 27) bật phần native cùng entitlement riêng và yêu cầu SDK 27. Một số API playback configuration xuất hiện từ iOS 26.4 trong tài liệu, nhưng cấu hình demo native này đặt mức tối thiểu iOS 27 cho entitlement video.

Tham khảo Apple:

- [CarPlay — Video in the car](https://developer.apple.com/carplay/)
- [CarPlay Developer Guide — phiên bản và entitlement](https://developer.apple.com/download/files/CarPlay-Developer-Guide.pdf)
- [AVPlayer external playback](https://developer.apple.com/documentation/avfoundation/avplayer/allowsexternalplayback)
- [Preparing your iOS app for CarPlay development](https://developer.apple.com/documentation/carplay/preparing-your-ios-app-for-carplay-development)

## Cấu trúc

- `App/`: UIKit app entry, iPhone scene hosting SwiftUI, shared dependencies.
- `CarPlay/`: scene lifecycle, manager, root và các system template.
- `CarPlay/Models/`: model thuần Swift dùng chung, không import CarPlay.
- `Data/Repository/`, `Data/Services/`: danh mục và nội dung demo; thay implementation repository để nối backend.
- `Playback/PlaybackManager.swift`: AVPlayer duy nhất, queue, metadata, remote commands, interruption/route handling.
- `Resources/`: ba video H.264/AAC MP4 640×360, 12 giây, cùng nguồn âm thanh WAV tự tổng hợp. Không cần Internet khi phát demo.
- `Tools/GenerateDemoVideo.swift`: công cụ macOS tạo lại video từ các WAV (chạy ngoài app target).

Build kiểm tra không ký:

```sh
xcodebuild -project CarPlayExp.xcodeproj -scheme CarPlayExp \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/CarPlayExp-build CODE_SIGNING_ALLOWED=NO build
```

Simulator: chạy app iPhone, chọn **I/O → External Displays → CarPlay** (tên menu có thể khác tùy bản Simulator) để kiểm tra template. Luồng AirPlay video cần kiểm tra trên iPhone và xe hỗ trợ thực tế.

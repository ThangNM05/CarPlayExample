//
//  ContentView.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import AVKit
import SwiftUI

struct ContentView: View {
    @State private var showsVideo = false
    let dependencies: AppDependencies
    @ObservedObject private var playback: PlaybackManager
    @ObservedObject private var carPlayStatus: CarPlayConnectionStatus

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        playback = dependencies.playback
        carPlayStatus = dependencies.carPlayStatus
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    #if AIRPLAY_DEMO
                    Label("Sẵn sàng phát video qua AirPlay", systemImage: "airplay.video")
                    Text("Chọn video, mở nút AirPlay rồi chọn màn hình xe hỗ trợ video khi đỗ.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    #else
                    Label(carPlayStatus.isConnected ? "CarPlay đã kết nối" : "Sẵn sàng kết nối CarPlay",
                          systemImage: carPlayStatus.isConnected ? "car.fill" : "cable.connector")
                        .foregroundStyle(carPlayStatus.isConnected ? .green : .secondary)
                    if carPlayStatus.isConnected {
                        Label(carPlayStatus.supportsNativeVideo ? "CarPlay hỗ trợ video native" : "CarPlay đang dùng giao diện audio",
                              systemImage: carPlayStatus.supportsNativeVideo ? "play.rectangle" : "music.note")
                            .font(.subheadline)
                        if carPlayStatus.supportsNativeVideo {
                            Text("Khả năng hiển thị hình ảnh do hệ thống CarPlay quyết định theo trạng thái xe.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Text(carPlayStatus.supportsNativeVideo
                         ? "Chọn nội dung trên màn hình xe để xem video khi đỗ. iPhone và CarPlay dùng chung trình phát và danh sách phát."
                         : "Chọn nội dung ở đây hoặc trên màn hình xe. Hai giao diện dùng chung video và trình phát. Để xem trên xe khi đỗ, mở video rồi chọn màn hình xe trong AirPlay.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    #endif
                }
                ForEach(dependencies.repository.categories) { category in
                    Section(category.title) {
                        ForEach(dependencies.repository.items(in: category)) { item in
                            Button {
                                do {
                                    try playback.play(item, queue: dependencies.repository.items(in: category))
                                    showsVideo = true
                                } catch { /* PlaybackManager publishes the error. */ }
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: item.symbol).font(.title2).frame(width: 32)
                                    VStack(alignment: .leading) {
                                        Text(item.title).font(.headline)
                                        Text(item.subtitle).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: playback.currentItem == item && playback.isPlaying ? "waveform" : "play.circle.fill")
                                }.padding(.vertical, 6)
                            }
                        }
                    }
                }
                if let error = playback.errorMessage ?? carPlayStatus.errorMessage {
                    Section("Thông báo") { Text(error).foregroundStyle(.red) }
                }
                Section("Demo offline") {
                    Text("Ba video MP4 có hình và âm thanh, có sẵn trong app, tự chuyển sau 12 giây. Trên xe hỗ trợ video, chọn nội dung để xem khi đỗ. Bạn cũng có thể mở video trên iPhone và chọn màn hình xe qua AirPlay.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Hành trình")
            .sheet(isPresented: $showsVideo) {
                NavigationStack {
                    SharedVideoPlayer(player: playback.player)
                        .ignoresSafeArea(edges: .bottom)
                        .navigationTitle(playback.currentItem?.title ?? "Video")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                AirPlayRoutePicker().frame(width: 44, height: 44)
                                    .accessibilityLabel("Chọn màn hình AirPlay")
                            }
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Đóng") { showsVideo = false }
                            }
                        }
                        .safeAreaInset(edge: .bottom) {
                            Text(playback.isExternalPlaybackActive
                                 ? "Đang phát trên màn hình ngoài"
                                 : "Chọn AirPlay để phát lên màn hình xe khi đỗ.")
                                .font(.footnote).padding().frame(maxWidth: .infinity)
                                .background(.regularMaterial)
                        }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let item = playback.currentItem {
                    VStack(spacing: 10) {
                        Button { showsVideo = true } label: {
                            Label(item.title, systemImage: "play.rectangle.fill").font(.headline)
                        }
                        ProgressView(value: min(playback.elapsed, playback.duration), total: max(playback.duration, 1))
                        HStack(spacing: 44) {
                            Button(action: playback.previous) { Image(systemName: "backward.fill") }
                                .accessibilityLabel("Bài trước")
                            Button(action: playback.toggle) {
                                Image(systemName: playback.isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.largeTitle)
                            }.accessibilityLabel(playback.isPlaying ? "Tạm dừng" : "Phát")
                            Button(action: playback.next) { Image(systemName: "forward.fill") }
                                .accessibilityLabel("Bài tiếp")
                        }.font(.title2)
                    }.padding().background(.regularMaterial)
                }
            }
        }
    }
}

#Preview { ContentView(dependencies: .shared) }

// UIKit AVKit controls retain native full-screen and AirPlay video support.
private struct SharedVideoPlayer: UIViewControllerRepresentable {
    let player: AVPlayer
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.allowsPictureInPicturePlayback = true
        controller.updatesNowPlayingInfoCenter = false
        return controller
    }
    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        controller.player = player
    }
}

private struct AirPlayRoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.prioritizesVideoDevices = true
        return picker
    }
    func updateUIView(_ view: AVRoutePickerView, context: Context) {}
}

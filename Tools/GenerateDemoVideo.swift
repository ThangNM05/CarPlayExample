import AVFoundation
import CoreGraphics
import CoreText
import Foundation

@main struct GenerateDemo {
    static func main() async throws {
        let base = URL(fileURLWithPath: CommandLine.arguments[1])
        for (index, name) in ["morning", "evening", "journey"].enumerated() {
            let silent = URL(fileURLWithPath: "/tmp/CarPlayExp-\(name)-silent.mov")
            try? FileManager.default.removeItem(at: silent)
            let writer = try AVAssetWriter(outputURL: silent, fileType: .mov)
            let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 640, AVVideoHeightKey: 360])
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB, kCVPixelBufferWidthKey as String: 640, kCVPixelBufferHeightKey as String: 360, kCVPixelBufferCGImageCompatibilityKey as String: true, kCVPixelBufferCGBitmapContextCompatibilityKey as String: true])
            writer.add(input)
            writer.startWriting()
            writer.startSession(atSourceTime: .zero)
            for frame in 0..<180 {
                while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(10)) }
                var buffer: CVPixelBuffer?
                CVPixelBufferCreate(kCFAllocatorDefault, 640, 360, kCVPixelFormatType_32ARGB, nil, &buffer)
                guard let buffer else { fatalError("Pixel buffer allocation failed") }
                CVPixelBufferLockBaseAddress(buffer, [])
                let context = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: 640, height: 360, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)!
                context.setFillColor(CGColor(red: 0.03, green: 0.08 + Double(index)*0.04, blue: 0.18, alpha: 1))
                context.fill(CGRect(x: 0, y: 0, width: 640, height: 360))
                for j in 0..<7 {
                    let x = (Double(frame)*3 + Double(j)*105).truncatingRemainder(dividingBy: 800)-80
                    context.setFillColor(CGColor(red: 0.15 + Double(index)*0.18, green: 0.65, blue: 0.85, alpha: 0.2))
                    context.fillEllipse(in: CGRect(x: x, y: Double(j%3)*80, width: 150, height: 150))
                }
                let labels = ["CARPLAY VIDEO DEMO", name.uppercased(), String(format: "%02d:%02d / 00:12", frame/15/60, frame/15%60)]
                for (lineIndex, label) in labels.enumerated() {
                    let font = CTFontCreateWithName("Helvetica-Bold" as CFString, lineIndex == 0 ? 32 : 24, nil)
                    let text = NSAttributedString(string: label, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 1)])
                    context.textPosition = CGPoint(x: 42, y: 260-lineIndex*65)
                    CTLineDraw(CTLineCreateWithAttributedString(text), context)
                }
                context.setFillColor(CGColor(red: 0.2, green: 0.9, blue: 0.7, alpha: 1))
                context.fill(CGRect(x: 42, y: 45, width: 556*Double(frame)/179, height: 8))
                CVPixelBufferUnlockBaseAddress(buffer, [])
                guard adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(frame), timescale: 15)) else { throw writer.error! }
            }
            input.markAsFinished()
            await writer.finishWriting()
            if let error = writer.error { throw error }
            let composition = AVMutableComposition()
            let video = AVURLAsset(url: silent)
            let audio = AVURLAsset(url: base.appendingPathComponent("\(name).wav"))
            let range = CMTimeRange(start: .zero, duration: CMTime(seconds: 12, preferredTimescale: 600))
            let videoTrack = try await video.loadTracks(withMediaType: .video)[0]
            let audioTrack = try await audio.loadTracks(withMediaType: .audio)[0]
            try composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!.insertTimeRange(range, of: videoTrack, at: .zero)
            try composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!.insertTimeRange(range, of: audioTrack, at: .zero)
            let output = base.appendingPathComponent("\(name).mp4")
            try? FileManager.default.removeItem(at: output)
            let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPreset640x480)!
            try await export.export(to: output, as: .mp4)
            print("Generated \(output.lastPathComponent)")
        }
    }
}

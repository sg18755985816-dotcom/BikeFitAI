import SwiftUI

struct SkeletonLinesView: View {
    let frame: PoseFrame
    let size: CGSize
    let color: Color
    var opacity: Double = 1.0

    private let edges: [(JointKey, JointKey)] = [
        (.ear, .shoulder),
        (.shoulder, .elbow),
        (.elbow, .wrist),
        (.shoulder, .hip),
        (.hip, .knee),
        (.knee, .ankle),
        (.ankle, .foot)
    ]

    var body: some View {
        Canvas { context, canvasSize in
            for (aKey, bKey) in edges {
                guard let a = frame.point(for: aKey), let b = frame.point(for: bKey) else { continue }
                var path = Path()
                path.move(to: CGPoint(x: a.x * canvasSize.width, y: a.y * canvasSize.height))
                path.addLine(to: CGPoint(x: b.x * canvasSize.width, y: b.y * canvasSize.height))
                context.stroke(path, with: .color(color.opacity(opacity)), lineWidth: 3.5)
            }

            for key in JointKey.allCases {
                guard let pt = frame.point(for: key) else { continue }
                let center = CGPoint(x: pt.x * canvasSize.width, y: pt.y * canvasSize.height)
                let rect = CGRect(x: center.x - 4.5, y: center.y - 4.5, width: 9, height: 9)
                context.fill(Path(ellipseIn: rect), with: .color(color.opacity(opacity)))
            }
        }
        .frame(width: size.width, height: size.height)
    }
}

struct SkeletonReplayView: View {
    let frames: [PoseFrame]
    let calibration: CalibrationConfig

    @State private var currentIndex: Int = 0
    @State private var isPlaying: Bool = true
    @State private var playbackSpeed: Double = 0.5

    private var activeFrame: PoseFrame? {
        guard !frames.isEmpty else { return nil }
        return frames[min(max(currentIndex, 0), frames.count - 1)]
    }

    private var liveKneeAngle: Double {
        guard let f = activeFrame,
              let h = f.point(for: .hip),
              let k = f.point(for: .knee),
              let a = f.point(for: .ankle) else { return 0 }
        return GeometryMath.interiorAngle(a: h, vertex: k, b: a, aspectRatio: calibration.aspectRatio)
    }

    private var liveHipAngle: Double {
        guard let f = activeFrame,
              let s = f.point(for: .shoulder),
              let h = f.point(for: .hip),
              let k = f.point(for: .knee) else { return 0 }
        return GeometryMath.interiorAngle(a: s, vertex: h, b: k, aspectRatio: calibration.aspectRatio)
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.black.opacity(0.92))
                    .aspectRatio(calibration.aspectRatio, contentMode: .fit)

                if let frame = activeFrame {
                    GeometryReader { geo in
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: geo.size.height * 0.76))
                            p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height * 0.76))
                        }
                        .stroke(Color.white.opacity(0.15), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                        SkeletonLinesView(frame: frame, size: geo.size, color: .cyan)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "膝角 %.1f° · 髋角 %.1f°", liveKneeAngle, liveHipAngle))
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                    Text("帧 \(currentIndex + 1) / \(max(frames.count, 1))")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                }
                .padding(8)
                .background(.black.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))

            if frames.count > 1 {
                Slider(
                    value: Binding(
                        get: { Double(currentIndex) },
                        set: { isPlaying = false; currentIndex = Int($0) }
                    ),
                    in: 0...Double(frames.count - 1),
                    step: 1
                )
            }

            HStack(spacing: 14) {
                Button {
                    isPlaying = false
                    currentIndex = max(0, currentIndex - 1)
                } label: {
                    Label("-1帧", systemImage: "backward.frame.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)

                Button {
                    isPlaying.toggle()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .frame(width: 28)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    isPlaying = false
                    currentIndex = min(max(frames.count - 1, 0), currentIndex + 1)
                } label: {
                    Label("+1帧", systemImage: "forward.frame.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)

                Spacer()

                Picker("倍速", selection: $playbackSpeed) {
                    Text("0.25x").tag(0.25)
                    Text("0.5x").tag(0.5)
                    Text("1.0x").tag(1.0)
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
            }
        }
        .task(id: "\(isPlaying)_\(playbackSpeed)") {
            guard isPlaying, frames.count > 1 else { return }
            let intervalNS = UInt64((1.0 / (60.0 * playbackSpeed)) * 1_000_000_000)
            while !Task.isCancelled && isPlaying {
                try? await Task.sleep(nanoseconds: max(intervalNS, 16_000_000))
                await MainActor.run {
                    currentIndex = (currentIndex + 1) % frames.count
                }
            }
        }
    }
}

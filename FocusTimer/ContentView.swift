import SwiftUI
import UIKit

enum TimerMode: String, CaseIterable, Identifiable {
    case focus = "专注"
    case shortBreak = "短休息"
    case longBreak = "长休息"

    var id: String { rawValue }

    var duration: Int {
        switch self {
        case .focus: return 25 * 60
        case .shortBreak: return 5 * 60
        case .longBreak: return 15 * 60
        }
    }

    var color: Color {
        switch self {
        case .focus: return Color(red: 0.95, green: 0.38, blue: 0.34)
        case .shortBreak: return Color(red: 0.24, green: 0.74, blue: 0.58)
        case .longBreak: return Color(red: 0.33, green: 0.56, blue: 0.92)
        }
    }

    var icon: String {
        switch self {
        case .focus: return "flame.fill"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "moon.stars.fill"
        }
    }
}

@MainActor
final class TimerModel: ObservableObject {
    @Published var mode: TimerMode = .focus
    @Published var remaining: Int = TimerMode.focus.duration
    @Published var isRunning = false
    @Published var completedFocusSessions = 0

    private var timer: Timer?

    var progress: Double {
        let total = Double(mode.duration)
        guard total > 0 else { return 0 }
        return 1 - Double(remaining) / total
    }

    var timeText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    func toggle() {
        if isRunning { pause() } else { start() }
    }

    func start() {
        guard !isRunning, remaining > 0 else { return }
        isRunning = true
        timer?.invalidate()
        let newTimer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    func pause() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }

    func reset() {
        pause()
        remaining = mode.duration
    }

    func select(_ newMode: TimerMode) {
        guard newMode != mode else { return }
        pause()
        mode = newMode
        remaining = newMode.duration
    }

    private func tick() {
        guard remaining > 0 else {
            pause()
            return
        }
        remaining -= 1
        if remaining == 0 {
            finishSession()
        }
    }

    private func finishSession() {
        pause()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if mode == .focus {
            completedFocusSessions += 1
            mode = completedFocusSessions % 4 == 0 ? .longBreak : .shortBreak
        } else {
            mode = .focus
        }
        remaining = mode.duration
    }
}

struct ContentView: View {
    @StateObject private var model = TimerModel()

    var body: some View {
        ZStack {
            background
            VStack(spacing: 24) {
                header
                modePicker
                Spacer(minLength: 0)
                ring
                Spacer(minLength: 0)
                controls
                footer
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .preferredColorScheme(.dark)
    }

    private var background: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.11)
            RadialGradient(
                colors: [model.mode.color.opacity(0.55), .clear],
                center: .top,
                startRadius: 20,
                endRadius: 520
            )
            .animation(.easeInOut(duration: 0.5), value: model.mode)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("番茄钟")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("保持专注，一次只做一件事")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer()
        }
    }

    private var modePicker: some View {
        HStack(spacing: 8) {
            ForEach(TimerMode.allCases) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        model.select(item)
                    }
                } label: {
                    Text(item.rawValue)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(model.mode == item ? .white : .white.opacity(0.65))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(model.mode == item ? item.color.opacity(0.85) : Color.white.opacity(0.08))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(Capsule().fill(Color.white.opacity(0.06)))
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 18)
            Circle()
                .trim(from: 0, to: max(model.progress, 0.001))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [model.mode.color, .white]),
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 18, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.3), value: model.progress)
            VStack(spacing: 6) {
                Image(systemName: model.mode.icon)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(model.mode.color)
                Text(model.timeText)
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(model.mode.rawValue)
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: 270, height: 270)
        .padding(10)
    }

    private var controls: some View {
        HStack(spacing: 28) {
            Button {
                model.reset()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Color.white.opacity(0.1)))
            }
            .buttonStyle(.plain)

            Button {
                model.toggle()
            } label: {
                Image(systemName: model.isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 84, height: 84)
                    .background(
                        Circle()
                            .fill(model.mode.color)
                            .shadow(color: model.mode.color.opacity(0.6), radius: 18, x: 0, y: 8)
                    )
            }
            .buttonStyle(.plain)

            Button {
                model.select(model.mode == .focus ? .shortBreak : .focus)
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Color.white.opacity(0.1)))
            }
            .buttonStyle(.plain)
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(model.mode.color)
            Text("已完成 \(model.completedFocusSessions) 个番茄")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Capsule().fill(Color.white.opacity(0.08)))
    }
}
